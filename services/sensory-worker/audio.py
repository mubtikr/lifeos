"""Ephemeral raw-audio utilities: PCM decode, WAV framing, VAD and diarization.

Every byte handled here stays in process memory (or an unlinked temp directory
owned by the STT adapter) and is explicitly wiped by the pipeline `finally`
block — the worker never writes raw audio to disk or logs.
"""

from __future__ import annotations

import base64
import io
import math
import struct
import wave
from dataclasses import dataclass

SAMPLE_RATE = 16_000


def decode_pcm16_base64(chunks: list[str]) -> bytes:
    """Decodes base64 PCM16LE chunks into one raw byte buffer."""
    joined = bytearray()
    for chunk in chunks:
        if not chunk:
            continue
        try:
            joined.extend(base64.b64decode(chunk, validate=True))
        except (ValueError, TypeError) as error:
            raise ValueError("invalid base64 audio chunk") from error
    if len(joined) % 2 != 0:
        raise ValueError("pcm16 audio must contain an even number of bytes")
    return bytes(joined)


def wipe_buffer(buffer: bytearray) -> int:
    """Zeroes a mutable buffer in place and returns how many bytes were wiped."""
    size = len(buffer)
    for index in range(size):
        buffer[index] = 0
    buffer.clear()
    return size


def pcm16_to_float_samples(raw: bytes) -> list[float]:
    """Converts signed 16-bit little-endian PCM into normalized floats."""
    count = len(raw) // 2
    if count == 0:
        return []
    values = struct.unpack(f"<{count}h", raw[: count * 2])
    return [value / 32768.0 for value in values]


def resample_linear(samples: list[float], source_rate: int, target_rate: int = SAMPLE_RATE) -> list[float]:
    """Linear resampling for edge nodes that stream at 48k/24k/8k."""
    if source_rate == target_rate or not samples:
        return list(samples)
    if source_rate <= 0 or target_rate <= 0:
        raise ValueError("sample rates must be positive")
    ratio = source_rate / target_rate
    length = int(len(samples) / ratio)
    output: list[float] = []
    for index in range(length):
        position = index * ratio
        left = int(position)
        right = min(left + 1, len(samples) - 1)
        fraction = position - left
        output.append(samples[left] * (1 - fraction) + samples[right] * fraction)
    return output


def encode_wav(samples: list[float], sample_rate: int = SAMPLE_RATE) -> bytes:
    """Encodes normalized float mono samples as a 16-bit WAV byte string."""
    frames = bytearray()
    for sample in samples:
        clamped = max(-1.0, min(1.0, sample))
        frames.extend(struct.pack("<h", int(clamped * 32767)))
    out = io.BytesIO()
    with wave.open(out, "wb") as writer:
        writer.setnchannels(1)
        writer.setsampwidth(2)
        writer.setframerate(sample_rate)
        writer.writeframes(bytes(frames))
    return out.getvalue()


@dataclass(frozen=True)
class SpeechSegment:
    """One VAD-detected speech span in 16 kHz mono samples."""

    start_seconds: float
    end_seconds: float
    samples: tuple[float, ...]


class EnergyVad:
    """Adaptive-energy VAD fallback used when the Silero ONNX model is absent."""

    name = "energy_vad"

    def __init__(
        self,
        sample_rate: int = SAMPLE_RATE,
        frame_ms: int = 30,
        threshold: float = 0.012,
        min_speech_ms: int = 240,
        min_silence_ms: int = 360,
        pad_ms: int = 90,
    ) -> None:
        self.sample_rate = sample_rate
        self.frame_size = max(1, sample_rate * frame_ms // 1000)
        self.threshold = threshold
        self.min_speech_frames = max(1, min_speech_ms // frame_ms)
        self.min_silence_frames = max(1, min_silence_ms // frame_ms)
        self.pad_frames = max(0, pad_ms // frame_ms)

    @staticmethod
    def _rms(frame: list[float]) -> float:
        if not frame:
            return 0.0
        return math.sqrt(sum(value * value for value in frame) / len(frame))

    def segment(self, samples: list[float]) -> list[SpeechSegment]:
        if not samples:
            return []
        frames: list[list[float]] = [
            samples[offset : offset + self.frame_size]
            for offset in range(0, len(samples), self.frame_size)
            if len(samples[offset : offset + self.frame_size]) == self.frame_size
        ]
        energies = [self._rms(frame) for frame in frames]
        active = [energy >= self.threshold for energy in energies]
        spans: list[tuple[int, int]] = []
        start: int | None = None
        silence_run = 0
        for index, is_active in enumerate(active):
            if is_active:
                if start is None:
                    start = max(0, index - self.pad_frames)
                silence_run = 0
            elif start is not None:
                silence_run += 1
                if silence_run >= self.min_silence_frames:
                    end = max(start + 1, index - silence_run + 1 + self.pad_frames)
                    if index - silence_run - start + 1 >= self.min_speech_frames:
                        spans.append((start, min(end, len(frames))))
                    start = None
                    silence_run = 0
        if start is not None:
            end = min(len(frames), len(frames))
            if len(frames) - start >= self.min_speech_frames:
                spans.append((start, end))
        segments: list[SpeechSegment] = []
        for begin, end in spans:
            chunk: list[float] = []
            for frame in frames[begin:end]:
                chunk.extend(frame)
            segments.append(
                SpeechSegment(
                    start_seconds=begin * self.frame_size / self.sample_rate,
                    end_seconds=min(end * self.frame_size, len(samples)) / self.sample_rate,
                    samples=tuple(chunk),
                )
            )
        return segments

    def close(self) -> None:
        """Releases any resources; the energy fallback holds none."""


_BAND_FREQUENCIES = (220.0, 440.0, 880.0, 1320.0, 1760.0, 2640.0)


def _speaker_features(samples: tuple[float, ...], sample_rate: int) -> list[float]:
    """Cheap acoustic signature: log energies at six voice-band frequencies."""
    window_len = min(len(samples), sample_rate // 2)
    if window_len < 64:
        return [0.0] * (len(_BAND_FREQUENCIES) + 1)
    step = max(1, window_len // 4096)
    frames = samples[:window_len:step]
    zero_crossings = sum(
        1
        for index in range(1, len(frames))
        if (frames[index - 1] < 0.0) != (frames[index] < 0.0)
    )
    features: list[float] = [zero_crossings / max(1, len(frames))]
    for frequency in _BAND_FREQUENCIES:
        omega = 2.0 * math.pi * frequency / sample_rate
        coefficient = 2.0 * math.cos(omega)
        s_prev = 0.0
        s_prev2 = 0.0
        for sample in frames:
            s = sample + coefficient * s_prev - s_prev2
            s_prev2 = s_prev
            s_prev = s
        power = s_prev2 * s_prev2 + s_prev * s_prev - coefficient * s_prev * s_prev2
        features.append(math.log1p(max(0.0, power)))
    norm = math.sqrt(sum(value * value for value in features)) or 1.0
    return [value / norm for value in features]


def _cosine(left: list[float], right: list[float]) -> float:
    return sum(a * b for a, b in zip(left, right, strict=False))


class AcousticDiarizer:
    """Local speaker clusterer with a pure-Python acoustic fallback."""

    name = "acoustic_cluster"

    def __init__(self, sample_rate: int = SAMPLE_RATE, similarity_threshold: float = 0.94) -> None:
        self.sample_rate = sample_rate
        self.similarity_threshold = similarity_threshold

    def assign(
        self, segments: list[SpeechSegment], samples: list[float] | None = None
    ) -> list[str]:
        del samples
        centroids: list[list[float]] = []
        counts: list[int] = []
        labels: list[str] = []
        for segment in segments:
            features = _speaker_features(segment.samples, self.sample_rate)
            best_index = -1
            best_score = -1.0
            for index, centroid in enumerate(centroids):
                score = _cosine(features, centroid)
                if score > best_score:
                    best_score = score
                    best_index = index
            if best_index >= 0 and best_score >= self.similarity_threshold:
                counts[best_index] += 1
                centroid = centroids[best_index]
                centroids[best_index] = [
                    (centroid[i] * (counts[best_index] - 1) + features[i]) / counts[best_index]
                    for i in range(len(centroid))
                ]
                labels.append(f"Speaker_{best_index + 1:02d}")
            else:
                centroids.append(features)
                counts.append(1)
                labels.append(f"Speaker_{len(centroids):02d}")
        return labels
