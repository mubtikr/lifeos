# LifeOS Sensory Worker (TASK-505A)

Local bilingual (Egyptian Arabic + English) meeting audio worker implementing
the five-stage edge-to-memory pipeline from Doc 03 §5.4:

1. **VAD** — `sherpa-onnx` Silero VAD when `SENSORY_VAD_MODEL_PATH` points at
   `silero_vad.onnx`; otherwise an adaptive-energy VAD falls back locally so
   silence never leaves the machine.
2. **Diarization** — `sherpa-onnx` offline speaker diarization (pyannote
   segmentation + speaker embedding models) when both model paths exist;
   otherwise a local six-band acoustic clusterer (`Speaker_01`, `Speaker_02`).
3. **Local bilingual STT** — `whisper-large-v3-turbo` via `whisper-cli`
   (`SENSORY_STT_ENGINE=whisper_cpp`, default) or `sherpa-onnx`
   `OfflineRecognizer` (`SENSORY_STT_ENGINE=sherpa_onnx`) with
   `SENSORY_STT_LANGUAGE=auto` for Arabic/English code-switching.
4. **Laya Schema #5 gatekeeper** — `gatekeeper.py` mirrors the Rust domain
   classifier: meeting decisions, commitments by/to me, ideas, people insights
   and family moments are kept; casual smalltalk and noise are dropped in RAM
   with **zero System 2 tokens**.
5. **Sanctuary Privacy Engine** — `privacy.py` blocks capture during the 5 daily
   Prayer Windows, Sleep Hours and Private Rooms; Pause Listening / Forget Last
   5 Minutes voice commands wipe the in-memory buffers and recent utterances.

Raw audio lives only in an in-memory `bytearray` for the request lifetime and is
zeroed/cleared in a `finally` block. The worker never writes audio to disk
(whisper.cpp input uses an auto-deleted temp directory), never logs audio or
secrets, and forwards only kept utterances to the backend ingest endpoint.

## Endpoints

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/health/live` | Liveness probe |
| GET | `/health/ready` | Engine readiness + zero-raw-audio retention flag |
| POST | `/v1/audio/process` | PCM16 chunks -> VAD -> diarization -> STT -> gatekeeper |
| POST | `/v1/utterances/gate` | Gate already-transcribed utterances locally |
| POST | `/v1/privacy/command` | Apply Pause Listening / Forget Last 5 Min by text |
| POST | `/v1/privacy/resume` | Resume a paused device |
| POST | `/v1/privacy/forget` | Wipe ephemeral buffer + recent utterances |

`POST /v1/audio/process` expects base64-encoded signed 16-bit little-endian PCM
chunks (`audio_chunks_base64`), `device_id`, `sequence_id`, and optional
`sample_rate_hz`, `room`, `meeting_title`, `policy` (same JSON shape as
`GET /api/v1/sensory/preferences`) and `now`. When configured with
`SENSORY_BACKEND_URL` and the caller sends `Authorization: Bearer <jwt>`, kept
utterances and privacy voice commands are forwarded to
`POST /api/v1/sensory/ingest` with an `Idempotency-Key`; audio chunks are not
forwarded because transcription already happened locally. Smalltalk-only
batches are never forwarded.

## Environment variables (names only)

| Name | Default | Notes |
|------|---------|-------|
| `SENSORY_WORKER_PORT` | `8010` | Bind port |
| `SENSORY_VAD_MODEL_PATH` | unset | `silero_vad.onnx` path |
| `SENSORY_VAD_THRESHOLD` | `0.5` | Silero speech threshold |
| `SENSORY_DIARIZATION_SEGMENTATION_MODEL_PATH` | unset | pyannote segmentation ONNX |
| `SENSORY_DIARIZATION_EMBEDDING_MODEL_PATH` | unset | speaker embedding ONNX |
| `SENSORY_DIARIZATION_THRESHOLD` | `0.55` | clustering threshold |
| `SENSORY_STT_ENGINE` | `whisper_cpp` | `whisper_cpp` or `sherpa_onnx` |
| `SENSORY_STT_MODEL_PATH` | unset | `ggml-large-v3-turbo.bin` |
| `SENSORY_WHISPER_BIN` | `whisper-cli` | whisper.cpp binary |
| `SENSORY_STT_ENCODER_PATH` / `SENSORY_STT_DECODER_PATH` / `SENSORY_STT_TOKENS_PATH` | unset | sherpa-onnx Whisper ONNX files |
| `SENSORY_STT_LANGUAGE` | `auto` | `auto`, `ar` or `en` |
| `SENSORY_STT_TIMEOUT_SECONDS` | `120` | per-segment transcription timeout |
| `SENSORY_MAX_AUDIO_BYTES` | `26214400` | request audio ceiling |
| `SENSORY_BACKEND_URL` | unset | e.g. `http://lifeos-backend:8080` (internal network) |

## Run locally

```bash
cd services/sensory-worker
python -m venv .venv && . .venv/bin/activate
pip install -r requirements-models.txt -r requirements-dev.txt
pytest
uvicorn main:app --host 0.0.0.0 --port 8010
```

The service boots without model files for gatekeeper/privacy testing; audio
requests that need transcription return `503 sensory_stt_unavailable` until an
STT model is configured. `fallback_utterances` can be supplied on
`/v1/audio/process` when an upstream node already ran local STT.

## Docker

```bash
docker build -t lifeos-sensory-worker services/sensory-worker
docker run --rm -p 8010:8010 \
  -v /path/to/models:/models:ro \
  -e SENSORY_VAD_MODEL_PATH=/models/silero_vad.onnx \
  -e SENSORY_STT_MODEL_PATH=/models/ggml-large-v3-turbo.bin \
  -e SENSORY_WHISPER_BIN=/usr/local/bin/whisper-cli \
  lifeos-sensory-worker
```

Deploy internally next to LiveKit and the backend on the same Coolify network;
do not expose a public domain for this service. Raw model weights and audio stay
on-device.
