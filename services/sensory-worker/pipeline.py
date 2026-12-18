"""Edge-to-memory sensory pipeline (Doc 03 §5.4).

Runs local VAD -> diarization -> bilingual STT -> Laya Schema #5 gatekeeper,
enforces the Sanctuary guardrails, and wipes raw audio buffers in a `finally`
block before returning. Only worth-remembering utterances are returned (or
forwarded to System 2 by the HTTP layer).
"""

from __future__ import annotations

import threading
from dataclasses import dataclass, field
from datetime import datetime, timezone

import gatekeeper
from audio import (
    SAMPLE_RATE,
    decode_pcm16_base64,
    pcm16_to_float_samples,
    resample_linear,
    wipe_buffer,
)
from engines import EngineUnavailable, Engines
from privacy import SanctuaryPolicy


@dataclass
class WorkerState:
    """Per-device ephemeral edge state (never persisted)."""

    paused_devices: set[str] = field(default_factory=set)
    buffers: dict[str, bytearray] = field(default_factory=dict)
    recent: dict[str, list[dict]] = field(default_factory=dict)
    lock: threading.Lock = field(default_factory=threading.Lock)

    def begin_buffer(self, device_id: str) -> bytearray:
        buffer = bytearray()
        with self.lock:
            self.buffers[device_id] = buffer
        return buffer

    def end_buffer(self, device_id: str) -> int:
        with self.lock:
            buffer = self.buffers.pop(device_id, None)
        return wipe_buffer(buffer) if buffer is not None else 0

    def wipe_device(self, device_id: str) -> tuple[int, int]:
        wiped_bytes = 0
        with self.lock:
            buffer = self.buffers.pop(device_id, None)
            if buffer is not None:
                wiped_bytes = wipe_buffer(buffer)
            recent = self.recent.pop(device_id, [])
            for item in recent:
                item.clear()
        return wiped_bytes, len(recent)

    def remember(self, device_id: str, utterances: list[dict]) -> None:
        with self.lock:
            bucket = self.recent.setdefault(device_id, [])
            bucket.extend(utterances)
            if len(bucket) > 512:
                dropped = bucket[:-512]
                bucket[:] = bucket[-512:]
                for item in dropped:
                    item.clear()

    def is_paused(self, device_id: str) -> bool:
        with self.lock:
            return device_id in self.paused_devices

    def set_paused(self, device_id: str, paused: bool) -> None:
        with self.lock:
            if paused:
                self.paused_devices.add(device_id)
            else:
                self.paused_devices.discard(device_id)

    def recent_count(self, device_id: str) -> int:
        with self.lock:
            return len(self.recent.get(device_id, []))


def _iso(now: datetime) -> str:
    if now.tzinfo is None:
        now = now.replace(tzinfo=timezone.utc)
    return now.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


@dataclass
class Utterance:
    """One transcript utterance supplied to the gatekeeper."""

    sequence_id: str
    text: str
    speaker_role_or_id: str | None = None


class SensoryPipeline:
    """Local VAD/diarization/STT + gatekeeper orchestration."""

    def __init__(self, engines: Engines, state: WorkerState | None = None) -> None:
        self.engines = engines
        self.state = state or WorkerState()

    def gate_utterances(
        self,
        utterances: list[Utterance],
        *,
        device_id: str | None = None,
        room: str | None = None,
        policy: SanctuaryPolicy | None = None,
        now: datetime | None = None,
        raw_audio_bytes: int = 0,
    ) -> dict:
        now = now or datetime.now(timezone.utc)
        policy = policy or SanctuaryPolicy()
        device_key = device_id or "edge"
        if device_id and self.state.is_paused(device_id):
            return self._terminal(
                "listening_paused",
                now,
                raw_audio_bytes,
                dropped=len(utterances),
                listening_paused=True,
            )
        reason = policy.active_reason(now, room)
        if reason is not None:
            wiped = self.state.end_buffer(device_key)
            return self._terminal(
                "sanctuary_muted",
                now,
                raw_audio_bytes + wiped,
                dropped=len(utterances),
                sanctuary_reason=reason,
                device_status=policy.status_for(reason),
            )
        for utterance in utterances:
            command = gatekeeper.privacy_command(utterance.text)
            if command == "forget_last_5_minutes":
                wiped_bytes, wiped_utterances = self.state.wipe_device(device_key)
                return self._terminal(
                    "voice_forgotten",
                    now,
                    raw_audio_bytes + wiped_bytes,
                    dropped=len(utterances),
                    voice_command=command,
                    voice_command_text=utterance.text,
                    voice_command_sequence_id=utterance.sequence_id,
                    wiped_utterances=wiped_utterances,
                )
            if command == "pause_listening":
                self.state.set_paused(device_key, True)
                wiped_bytes, wiped_utterances = self.state.wipe_device(device_key)
                return self._terminal(
                    "voice_paused",
                    now,
                    raw_audio_bytes + wiped_bytes,
                    dropped=len(utterances),
                    voice_command=command,
                    voice_command_text=utterance.text,
                    voice_command_sequence_id=utterance.sequence_id,
                    listening_paused=True,
                    wiped_utterances=wiped_utterances,
                )

        kept: list[dict] = []
        dropped: list[dict] = []
        for utterance in utterances:
            gated = gatekeeper.gate_utterance(
                utterance.text,
                utterance.sequence_id,
                utterance.speaker_role_or_id,
            )
            if gated["worth_remembering"]:
                kept.append(gated)
            else:
                dropped.append(
                    {
                        "sequence_id": utterance.sequence_id,
                        "segment_type": gated["segment_type"],
                        "worth_remembering": False,
                        "live_whisper_urgency": gated["live_whisper_urgency"],
                    }
                )
        self.state.remember(device_key, kept)
        status = "distilled" if kept else "dropped_in_ram"
        return {
            "status": status,
            "kept": kept,
            "dropped": dropped,
            "kept_count": len(kept),
            "dropped_count": len(dropped),
            "kept_utterances": len(kept),
            "dropped_in_ram": len(dropped),
            "system2_tokens_spent": len(kept),
            "listening_paused": bool(device_id and self.state.is_paused(device_id)),
            "voice_command": None,
            "sanctuary_reason": None,
            "raw_audio_bytes_wiped": raw_audio_bytes,
            "raw_bytes_retained": 0,
            "raw_audio_purged_at": _iso(now),
        }

    def process_audio(
        self,
        *,
        device_id: str,
        sequence_id: str,
        audio_chunks_base64: list[str],
        sample_rate: int = SAMPLE_RATE,
        room: str | None = None,
        policy: SanctuaryPolicy | None = None,
        now: datetime | None = None,
        fallback_utterances: list[Utterance] | None = None,
    ) -> dict:
        now = now or datetime.now(timezone.utc)
        policy = policy or SanctuaryPolicy()
        if self.engines.config.max_audio_bytes <= 0:
            raise ValueError("max_audio_bytes must be positive")
        buffer = self.state.begin_buffer(device_id)
        try:
            raw = decode_pcm16_base64(audio_chunks_base64)
            if len(raw) > self.engines.config.max_audio_bytes:
                raise ValueError("audio payload exceeds configured maximum")
            buffer.extend(raw)
            del raw
            if len(buffer) == 0:
                return self._terminal("dropped_in_ram", now, 0, dropped=0)
            if self.state.is_paused(device_id):
                wiped = self.state.end_buffer(device_id)
                return self._terminal(
                    "listening_paused", now, wiped, listening_paused=True
                )
            reason = policy.active_reason(now, room)
            if reason is not None:
                wiped = self.state.end_buffer(device_id)
                return self._terminal(
                    "sanctuary_muted",
                    now,
                    wiped,
                    sanctuary_reason=reason,
                    device_status=policy.status_for(reason),
                )
            if self.engines.transcriber is None:
                if fallback_utterances is not None:
                    wiped = self.state.end_buffer(device_id)
                    return self.gate_utterances(
                        fallback_utterances,
                        device_id=device_id,
                        room=room,
                        policy=policy,
                        now=now,
                        raw_audio_bytes=wiped,
                    )
                raise EngineUnavailable("local STT model is not configured")
            if sample_rate != SAMPLE_RATE and not (8_000 <= sample_rate <= 96_000):
                raise ValueError("unsupported sample rate")
            samples = pcm16_to_float_samples(bytes(buffer))
            samples = resample_linear(samples, sample_rate, SAMPLE_RATE)
            wiped = self.state.end_buffer(device_id)
            segments = self.engines.vad.segment(samples)
            if not segments:
                return self._terminal("dropped_in_ram", now, wiped, dropped=0)
            speakers = self.engines.diarizer.assign(segments, samples)
            utterances: list[Utterance] = []
            for index, segment in enumerate(segments):
                text = self.engines.transcriber.transcribe(
                    list(segment.samples), SAMPLE_RATE
                ).strip()
                if not text:
                    continue
                utterances.append(
                    Utterance(
                        sequence_id=f"{sequence_id}-{index}",
                        text=text,
                        speaker_role_or_id=speakers[index],
                    )
                )
            if not utterances:
                return self._terminal("dropped_in_ram", now, wiped, dropped=len(segments))
            result = self.gate_utterances(
                utterances,
                device_id=device_id,
                room=room,
                policy=policy,
                now=now,
                raw_audio_bytes=wiped,
            )
            result["vad_segments"] = len(segments)
            result["engines"] = self.engines.names
            return result
        finally:
            self.state.end_buffer(device_id)

    def resume(self, device_id: str) -> dict:
        self.state.set_paused(device_id, False)
        return {"status": "listening", "listening_paused": False}

    def forget(self, device_id: str, now: datetime | None = None) -> dict:
        now = now or datetime.now(timezone.utc)
        wiped_bytes, wiped_utterances = self.state.wipe_device(device_id)
        return {
            "status": "forgotten",
            "wiped_utterances": wiped_utterances,
            "raw_audio_bytes_wiped": wiped_bytes,
            "raw_bytes_retained": 0,
            "raw_audio_purged_at": _iso(now),
        }

    @staticmethod
    def _terminal(
        status: str,
        now: datetime,
        wiped_bytes: int,
        *,
        dropped: int = 0,
        listening_paused: bool = False,
        voice_command: str | None = None,
        sanctuary_reason: str | None = None,
        device_status: str | None = None,
        wiped_utterances: int = 0,
        voice_command_text: str | None = None,
        voice_command_sequence_id: str | None = None,
    ) -> dict:
        return {
            "status": status,
            "kept": [],
            "dropped": [],
            "kept_count": 0,
            "dropped_count": dropped,
            "kept_utterances": 0,
            "dropped_in_ram": dropped,
            "system2_tokens_spent": 0,
            "listening_paused": listening_paused,
            "voice_command": voice_command,
            "voice_command_text": voice_command_text,
            "voice_command_sequence_id": voice_command_sequence_id,
            "sanctuary_reason": sanctuary_reason,
            "device_status": device_status,
            "wiped_utterances": wiped_utterances,
            "raw_audio_bytes_wiped": wiped_bytes,
            "raw_bytes_retained": 0,
            "raw_audio_purged_at": _iso(now),
        }

