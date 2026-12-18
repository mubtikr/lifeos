"""LifeOS Sensory Worker — local bilingual meeting audio pipeline (TASK-505A).

FastAPI edge service:
  * `POST /v1/audio/process` — PCM16 audio -> local VAD/diarization/STT ->
    Laya Schema #5 gatekeeper -> optional System 2 backend ingest.
  * `POST /v1/utterances/gate` — gate already-transcribed utterances locally.
  * `POST /v1/privacy/command` — apply Pause Listening / Forget Last 5 Min.
  * `POST /v1/privacy/resume`, `POST /v1/privacy/forget`.
  * `GET  /health/live`, `GET /health/ready`.

Raw audio only lives in ephemeral RAM for the request lifetime and is wiped in a
`finally` block; nothing is persisted or logged.
"""

from __future__ import annotations

import os
from datetime import datetime
from typing import Any

import httpx
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

import gatekeeper
from engines import EngineUnavailable, build_engines
from pipeline import SensoryPipeline, Utterance
from privacy import SanctuaryPolicy


class Problem(Exception):
    """RFC 7807-style problem raised by worker endpoints."""

    def __init__(self, status: int, code: str, detail: str, title: str = "Sensory Worker Error") -> None:
        super().__init__(detail)
        self.status = status
        self.code = code
        self.detail = detail
        self.title = title


class UtteranceIn(BaseModel):
    sequence_id: str = ""
    text: str
    speaker_role_or_id: str | None = None
    live_whisper_urgency: int | None = None


class GateRequest(BaseModel):
    utterances: list[UtteranceIn] = Field(default_factory=list)
    device_id: str | None = None
    room: str | None = None
    meeting_title: str | None = None
    policy: dict[str, Any] | None = None
    now: datetime | None = None


class AudioProcessRequest(BaseModel):
    device_id: str
    sequence_id: str
    audio_chunks_base64: list[str] = Field(default_factory=list)
    sample_rate_hz: int = 16_000
    room: str | None = None
    meeting_title: str | None = None
    policy: dict[str, Any] | None = None
    now: datetime | None = None
    fallback_utterances: list[UtteranceIn] | None = None


class PrivacyCommandRequest(BaseModel):
    device_id: str
    text: str
    sequence_id: str = ""


class DeviceRequest(BaseModel):
    device_id: str


engines = build_engines()
pipeline = SensoryPipeline(engines)
app = FastAPI(title="LifeOS Sensory Worker", version="1.0.0")


@app.exception_handler(Problem)
async def problem_handler(request: Request, error: Problem) -> JSONResponse:
    return JSONResponse(
        status_code=error.status,
        content={
            "type": "about:blank",
            "title": error.title,
            "status": error.status,
            "detail": error.detail,
            "instance": request.url.path,
            "code": error.code,
        },
    )


def _policy(payload: dict[str, Any] | None) -> SanctuaryPolicy:
    try:
        return SanctuaryPolicy.from_dict(payload)
    except (KeyError, TypeError, ValueError) as error:
        raise Problem(400, "sensory_validation_error", f"invalid sanctuary policy: {error}") from error


def _utters(items: list[UtteranceIn]) -> list[Utterance]:
    return [
        Utterance(
            sequence_id=item.sequence_id,
            text=item.text,
            speaker_role_or_id=item.speaker_role_or_id,
        )
        for item in items
    ]


def _forward_utterances(result: dict[str, Any]) -> list[dict[str, Any]]:
    forwarded: list[dict[str, Any]] = []
    for item in result.get("kept", []):
        forwarded.append(
            {
                "sequence_id": item.get("sequence_id") or "edge-utterance",
                "text": item["text"],
                "speaker_role_or_id": item.get("speaker_role_or_id"),
                "source_modality": "ambient_sensory",
                "live_whisper_urgency": item.get("live_whisper_urgency"),
            }
        )
    if result.get("voice_command_text"):
        forwarded.append(
            {
                "sequence_id": result.get("voice_command_sequence_id") or "voice-command",
                "text": result["voice_command_text"],
                "speaker_role_or_id": "user",
                "source_modality": "ambient_sensory",
            }
        )
    return forwarded


async def _forward_to_backend(
    request: Request,
    *,
    device_id: str | None,
    sequence_id: str,
    room: str | None,
    meeting_title: str | None,
    result: dict[str, Any],
) -> dict[str, Any]:
    base_url = os.environ.get("SENSORY_BACKEND_URL", "").strip()
    authorization = request.headers.get("authorization")
    if not base_url or not authorization or not device_id:
        return result
    utterances = _forward_utterances(result)
    if not utterances:
        return result
    payload = {
        "device_id": device_id,
        "sequence_id": sequence_id,
        "room": room,
        "meeting_title": meeting_title,
        "utterances": utterances,
        "audio_chunks_base64": [],
    }
    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            response = await client.post(
                f"{base_url.rstrip('/')}/api/v1/sensory/ingest",
                json=payload,
                headers={
                    "Authorization": authorization,
                    "Idempotency-Key": sequence_id,
                },
            )
    except httpx.HTTPError as error:
        raise Problem(
            502,
            "sensory_backend_error",
            "could not reach the LifeOS sensory backend",
        ) from error
    if response.status_code not in (200, 201):
        raise Problem(
            502,
            "sensory_backend_error",
            f"backend ingest rejected the distilled payload ({response.status_code})",
        )
    try:
        result["backend_ingest"] = response.json()
    except ValueError:
        result["backend_ingest"] = {"status": "accepted"}
    return result


@app.exception_handler(EngineUnavailable)
async def engine_unavailable_handler(request: Request, error: EngineUnavailable) -> JSONResponse:
    return JSONResponse(
        status_code=503,
        content={
            "type": "about:blank",
            "title": "Local STT unavailable",
            "status": 503,
            "detail": str(error),
            "instance": request.url.path,
            "code": "sensory_stt_unavailable",
        },
    )


@app.get("/health/live")
async def live() -> dict[str, str]:
    return {"status": "live"}


@app.get("/health/ready")
async def ready() -> dict[str, Any]:
    return {
        "status": "ready",
        "engines": engines.names,
        "stt_ready": engines.stt_ready,
        "zero_raw_audio_retention": True,
        "backend_configured": bool(os.environ.get("SENSORY_BACKEND_URL")),
        "paused_devices": len(pipeline.state.paused_devices),
    }


@app.post("/v1/utterances/gate")
async def gate_utterances(body: GateRequest, request: Request) -> dict[str, Any]:
    policy = _policy(body.policy)
    result = pipeline.gate_utterances(
        _utters(body.utterances),
        device_id=body.device_id,
        room=body.room,
        policy=policy,
        now=body.now,
    )
    result = await _forward_to_backend(
        request,
        device_id=body.device_id,
        sequence_id="gate-" + (body.utterances[0].sequence_id if body.utterances else "batch"),
        room=body.room,
        meeting_title=body.meeting_title,
        result=result,
    )
    return result


@app.post("/v1/audio/process")
async def process_audio(body: AudioProcessRequest, request: Request) -> dict[str, Any]:
    policy = _policy(body.policy)
    try:
        result = pipeline.process_audio(
            device_id=body.device_id,
            sequence_id=body.sequence_id,
            audio_chunks_base64=body.audio_chunks_base64,
            sample_rate=sample_rate_hz(body.sample_rate_hz),
            room=body.room,
            policy=policy,
            now=body.now,
            fallback_utterances=(
                _utters(body.fallback_utterances) if body.fallback_utterances is not None else None
            ),
        )
    except ValueError as error:
        raise Problem(400, "sensory_validation_error", str(error)) from error
    result = await _forward_to_backend(
        request,
        device_id=body.device_id,
        sequence_id=body.sequence_id,
        room=body.room,
        meeting_title=body.meeting_title,
        result=result,
    )
    return result


def sample_rate_hz(value: int) -> int:
    if not 8_000 <= value <= 96_000:
        raise ValueError("sample_rate_hz must be between 8000 and 96000")
    return value


@app.post("/v1/privacy/command")
async def privacy_command(body: PrivacyCommandRequest, request: Request) -> dict[str, Any]:
    command = gatekeeper.privacy_command(body.text)
    if command is None:
        return {"status": "noop", "command": None}
    utterance = Utterance(sequence_id=body.sequence_id or "voice-command", text=body.text)
    result = pipeline.gate_utterances([utterance], device_id=body.device_id)
    result = await _forward_to_backend(
        request,
        device_id=body.device_id,
        sequence_id=body.sequence_id or "voice-command",
        room=None,
        meeting_title=None,
        result=result,
    )
    return result


@app.post("/v1/privacy/resume")
async def resume(body: DeviceRequest) -> dict[str, Any]:
    return pipeline.resume(body.device_id)


@app.post("/v1/privacy/forget")
async def forget(body: DeviceRequest) -> dict[str, Any]:
    result = pipeline.forget(body.device_id)
    result["recent_cached_after"] = pipeline.state.recent_count(body.device_id)
    return result
