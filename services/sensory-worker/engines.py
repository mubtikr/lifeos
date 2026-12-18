"""Configurable local model engines (sherpa-onnx VAD/diarization + whisper STT).

Model binaries never leave the machine and are only loaded when the documented
environment variables point at real files. Without models the service still
runs with the acoustic/energy fallbacks and returns a clear 503 for audio that
requires a speech recognizer.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Protocol

from audio import SAMPLE_RATE, AcousticDiarizer, EnergyVad, SpeechSegment, encode_wav


class EngineUnavailable(RuntimeError):
    """Raised when audio processing needs a model that is not configured."""


class VadEngine(Protocol):
    name: str

    def segment(self, samples: list[float]) -> list[SpeechSegment]: ...

    def close(self) -> None: ...


class DiarizerEngine(Protocol):
    name: str

    def assign(
        self, segments: list[SpeechSegment], samples: list[float] | None = None
    ) -> list[str]: ...


class TranscriberEngine(Protocol):
    name: str

    def transcribe(self, samples: list[float], sample_rate: int = SAMPLE_RATE) -> str: ...


@dataclass(frozen=True)
class EngineConfig:
    """Environment-driven engine configuration (values are never logged)."""

    vad_model_path: str | None = None
    vad_threshold: float = 0.5
    diarization_segmentation_model_path: str | None = None
    diarization_embedding_model_path: str | None = None
    diarization_threshold: float = 0.55
    stt_engine: str = "whisper_cpp"
    stt_model_path: str | None = None
    stt_encoder_path: str | None = None
    stt_decoder_path: str | None = None
    stt_tokens_path: str | None = None
    stt_language: str = "auto"
    whisper_bin: str = "whisper-cli"
    stt_timeout_seconds: int = 120
    max_audio_bytes: int = 25 * 1024 * 1024

    @classmethod
    def from_env(cls) -> "EngineConfig":
        def _float(name: str, default: float) -> float:
            raw = os.environ.get(name)
            try:
                return float(raw) if raw else default
            except ValueError:
                return default

        def _int(name: str, default: int) -> int:
            raw = os.environ.get(name)
            try:
                return int(raw) if raw else default
            except ValueError:
                return default

        def _path(name: str) -> str | None:
            value = os.environ.get(name)
            return value if value and Path(value).exists() else None

        return cls(
            vad_model_path=_path("SENSORY_VAD_MODEL_PATH"),
            vad_threshold=_float("SENSORY_VAD_THRESHOLD", 0.5),
            diarization_segmentation_model_path=_path("SENSORY_DIARIZATION_SEGMENTATION_MODEL_PATH"),
            diarization_embedding_model_path=_path("SENSORY_DIARIZATION_EMBEDDING_MODEL_PATH"),
            diarization_threshold=_float("SENSORY_DIARIZATION_THRESHOLD", 0.55),
            stt_engine=os.environ.get("SENSORY_STT_ENGINE", "whisper_cpp"),
            stt_model_path=_path("SENSORY_STT_MODEL_PATH"),
            stt_encoder_path=_path("SENSORY_STT_ENCODER_PATH"),
            stt_decoder_path=_path("SENSORY_STT_DECODER_PATH"),
            stt_tokens_path=_path("SENSORY_STT_TOKENS_PATH"),
            stt_language=os.environ.get("SENSORY_STT_LANGUAGE", "auto"),
            whisper_bin=os.environ.get("SENSORY_WHISPER_BIN", "whisper-cli"),
            stt_timeout_seconds=_int("SENSORY_STT_TIMEOUT_SECONDS", 120),
            max_audio_bytes=_int("SENSORY_MAX_AUDIO_BYTES", 25 * 1024 * 1024),
        )


class SileroVad:
    """sherpa-onnx Silero VAD wrapper (Doc 03 §5.4 Stage 1)."""

    name = "sherpa_onnx_silero_vad"

    def __init__(self, model_path: str, threshold: float, sample_rate: int = SAMPLE_RATE) -> None:
        import numpy as np
        import sherpa_onnx

        self._np = np
        self.sample_rate = sample_rate
        config = sherpa_onnx.VadModelConfig()
        config.silero_vad.model = model_path
        config.silero_vad.threshold = threshold
        config.silero_vad.min_silence_duration = 0.35
        config.silero_vad.min_speech_duration = 0.2
        config.silero_vad.max_speech_duration = 20.0
        config.silero_vad.window_size = 512
        config.sample_rate = sample_rate
        config.num_threads = 1
        self._vad = sherpa_onnx.VoiceActivityDetector(config, buffer_size_in_seconds=60)
        self._window = max(1, int(config.silero_vad.window_size))

    def segment(self, samples: list[float]) -> list[SpeechSegment]:
        if not samples:
            return []
        np = self._np
        waveform = np.asarray(samples, dtype=np.float32)
        for offset in range(0, len(waveform), self._window):
            self._vad.accept_waveform(waveform[offset : offset + self._window])
        self._vad.flush()
        segments: list[SpeechSegment] = []
        while not self._vad.empty():
            segment = self._vad.front
            start = int(segment.start)
            chunk = np.array(segment.samples, dtype=np.float32).tolist()
            segments.append(
                SpeechSegment(
                    start_seconds=start / self.sample_rate,
                    end_seconds=(start + len(chunk)) / self.sample_rate,
                    samples=tuple(chunk),
                )
            )
            self._vad.pop()
        return segments

    def close(self) -> None:
        self._vad = None


class SherpaDiarizer:
    """sherpa-onnx offline speaker diarization wrapper."""

    name = "sherpa_onnx_diarization"

    def __init__(
        self,
        segmentation_model_path: str,
        embedding_model_path: str,
        threshold: float = 0.55,
        sample_rate: int = SAMPLE_RATE,
    ) -> None:
        import sherpa_onnx

        self.sample_rate = sample_rate
        config = sherpa_onnx.OfflineSpeakerDiarizationConfig(
            segmentation=sherpa_onnx.OfflineSpeakerSegmentationModelConfig(
                pyannote=sherpa_onnx.OfflineSpeakerSegmentationPyannoteModelConfig(
                    model=segmentation_model_path
                ),
                num_threads=1,
            ),
            embedding=sherpa_onnx.SpeakerEmbeddingExtractorConfig(
                model=embedding_model_path, num_threads=1, debug=False
            ),
            clustering=sherpa_onnx.FastClusteringConfig(
                num_clusters=-1, threshold=threshold
            ),
            min_duration_on=0.3,
            min_duration_off=0.5,
        )
        self._diarizer = sherpa_onnx.OfflineSpeakerDiarization(config)
        self._fallback = AcousticDiarizer(self.sample_rate)

    def assign(
        self, segments: list[SpeechSegment], samples: list[float] | None = None
    ) -> list[str]:
        if not segments:
            return []
        if samples is None:
            return self._fallback.assign(segments)
        import numpy as np

        waveform = np.asarray(samples, dtype=np.float32)
        intervals = [
            (float(item.start), float(item.end), int(item.speaker))
            for item in self._diarizer.process(waveform)
        ]
        fallback = self._fallback.assign(segments)
        labels: list[str] = []
        for index, segment in enumerate(segments):
            best_speaker: int | None = None
            best_overlap = 0.0
            for start, end, speaker in intervals:
                overlap = max(
                    0.0, min(end, segment.end_seconds) - max(start, segment.start_seconds)
                )
                if overlap > best_overlap:
                    best_overlap = overlap
                    best_speaker = speaker
            labels.append(
                f"Speaker_{best_speaker + 1:02d}" if best_speaker is not None else fallback[index]
            )
        return labels


class WhisperCppTranscriber:
    """whisper.cpp CLI wrapper for local whisper-large-v3-turbo AR/EN STT."""

    name = "whisper_cpp_large_v3_turbo"

    def __init__(
        self,
        binary: str,
        model_path: str,
        language: str = "auto",
        timeout_seconds: int = 120,
    ) -> None:
        resolved = shutil.which(binary)
        if not resolved:
            raise EngineUnavailable(f"whisper binary not found: {binary}")
        if not Path(model_path).exists():
            raise EngineUnavailable("whisper model file missing")
        self.binary = resolved
        self.model_path = model_path
        self.language = language
        self.timeout_seconds = timeout_seconds

    def transcribe(self, samples: list[float], sample_rate: int = SAMPLE_RATE) -> str:
        if not samples:
            return ""
        with tempfile.TemporaryDirectory(prefix="lifeos-sensory-") as directory:
            wav_path = Path(directory) / "utterance.wav"
            output_prefix = Path(directory) / "transcript"
            wav_path.write_bytes(encode_wav(samples, sample_rate))
            command = [
                self.binary,
                "--model",
                self.model_path,
                "--file",
                str(wav_path),
                "--output-json",
                "--output-file",
                str(output_prefix),
                "--no-timestamps",
                "--language",
                self.language,
            ]
            try:
                completed = subprocess.run(
                    command,
                    capture_output=True,
                    text=True,
                    timeout=self.timeout_seconds,
                    check=False,
                )
            except subprocess.TimeoutExpired as error:
                raise EngineUnavailable("local whisper transcription timed out") from error
            if completed.returncode != 0:
                raise EngineUnavailable("local whisper transcription failed")
            json_path = Path(directory) / "transcript.json"
            if json_path.exists():
                payload = json.loads(json_path.read_text(encoding="utf-8"))
                pieces = [
                    str(item.get("text", "")).strip()
                    for item in payload.get("transcription", [])
                ]
                return " ".join(piece for piece in pieces if piece).strip()
            return completed.stdout.strip()


class SherpaWhisperTranscriber:
    """sherpa-onnx OfflineRecognizer Whisper wrapper (large-v3-turbo ONNX)."""

    name = "sherpa_onnx_whisper_large_v3_turbo"

    def __init__(
        self,
        encoder_path: str,
        decoder_path: str,
        tokens_path: str,
        language: str = "auto",
    ) -> None:
        import sherpa_onnx

        options: dict = {
            "encoder": encoder_path,
            "decoder": decoder_path,
            "tokens": tokens_path,
            "num_threads": 2,
            "task": "transcribe",
        }
        if language and language != "auto":
            options["language"] = language
        self._recognizer = sherpa_onnx.OfflineRecognizer.from_whisper(**options)
        self._sample_rate = SAMPLE_RATE

    def transcribe(self, samples: list[float], sample_rate: int = SAMPLE_RATE) -> str:
        if not samples:
            return ""
        if sample_rate != self._sample_rate:
            from audio import resample_linear

            samples = resample_linear(samples, sample_rate, self._sample_rate)
        stream = self._recognizer.create_stream()
        stream.accept_waveform(self._sample_rate, samples)
        self._recognizer.decode_stream(stream)
        return str(stream.result.text).strip()


@dataclass
class Engines:
    """Active local engine bundle plus human-readable readiness details."""

    vad: VadEngine
    diarizer: DiarizerEngine
    transcriber: TranscriberEngine | None
    config: EngineConfig = field(default_factory=EngineConfig)

    @property
    def names(self) -> dict[str, str | None]:
        return {
            "vad": self.vad.name,
            "diarization": self.diarizer.name,
            "stt": self.transcriber.name if self.transcriber else None,
        }

    @property
    def stt_ready(self) -> bool:
        return self.transcriber is not None


def build_engines(config: EngineConfig | None = None) -> Engines:
    """Builds the best available local engines from the environment."""
    config = config or EngineConfig.from_env()
    if config.vad_model_path:
        try:
            vad: VadEngine = SileroVad(config.vad_model_path, config.vad_threshold)
        except Exception:
            vad = EnergyVad()
    else:
        vad = EnergyVad()

    if config.diarization_segmentation_model_path and config.diarization_embedding_model_path:
        try:
            diarizer: DiarizerEngine = SherpaDiarizer(
                config.diarization_segmentation_model_path,
                config.diarization_embedding_model_path,
                config.diarization_threshold,
            )
        except Exception:
            diarizer = AcousticDiarizer()
    else:
        diarizer = AcousticDiarizer()

    transcriber: TranscriberEngine | None = None
    if config.stt_engine == "sherpa_onnx" and all(
        (config.stt_encoder_path, config.stt_decoder_path, config.stt_tokens_path)
    ):
        try:
            transcriber = SherpaWhisperTranscriber(
                config.stt_encoder_path or "",
                config.stt_decoder_path or "",
                config.stt_tokens_path or "",
                config.stt_language,
            )
        except Exception:
            transcriber = None
    elif config.stt_model_path:
        try:
            transcriber = WhisperCppTranscriber(
                config.whisper_bin,
                config.stt_model_path,
                config.stt_language,
                config.stt_timeout_seconds,
            )
        except EngineUnavailable:
            transcriber = None
    return Engines(vad=vad, diarizer=diarizer, transcriber=transcriber, config=config)
