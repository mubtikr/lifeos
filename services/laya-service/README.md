# laya-service — Local Laya System 1

Containerized `laya-multilingual` (mmBERT-base) classifier serving the five typed
Laya decision schemas (Doc 04 §2.2) with conformal routing, protected by
`LAYA_API_KEY` (`X-API-Key`).

`POST /v1/classify` takes `{schema_name, state, category_candidates, asset_candidates}`
and returns `{schema_name, choice, noul, score, route, prediction_set}` — consumers gate
on `route`/`prediction_set`, never raw confidence. Schemas: `finance_triage`,
`screen_telemetry`, `notification_urgency`, `listing_sanitizer`, `utterance_gatekeeper`.
`GET /health/live` + `/health/ready` are unauthenticated.

Env: `LAYA_API_KEY` (required), `LAYA_MODEL_BACKEND` (`mock` | `laya`),
`LAYA_MODEL_ID`, `LAYA_CONFORMAL_THRESHOLD` (0.60, mock backend only),
`LAYA_UDS_PATH` (Unix socket instead of TCP `:8000`). Operators add `LAYA_API_KEY`
beside `LAYA_SERVICE_URL` in `deploy/lifeos.env.example`.

Tests: `pip install -r requirements-dev.txt && python -m pytest tests -q`; the same
suite measures the <150 ms budget against the laya agent when
`LAYA_MODEL_BACKEND=laya` on the model host (the `laya[serve]` runtime is in
`requirements.txt`).

## Local embedding worker (TASK-406)

`POST /v1/embed` (same `X-API-Key` auth) takes `{inputs: string[]}` (1–64
non-empty texts, Arabic + English) and returns `{model, dim: 1024, embeddings}`.
It backs the 3-tier memory engine's vector side (`VECTOR(1024)` columns):
$0 API cost, zero cloud leakage — inference is local ONNX (`fastembed`).

Env: `LAYA_EMBED_BACKEND` (`mock` default for local/test | `fastembed`; the
container image sets `fastembed` by default),
`EMBEDDING_MODEL` (default `BAAI/bge-m3`; `Qwen/Qwen3-Embedding-0.6B` is the
documented 1024-dim alternative). When the live model files are unavailable the
endpoint answers `503 application/problem+json`. Embedding tests live in
`tests/test_embeddings.py` and run with the same pytest command above.

## Weekly CPU fine-tuning & conformal calibration (TASK-405)

`POST /v1/train` (same `X-API-Key` auth) takes
`{rows: [{schema_name, state_json, predicted_label, confirmed_label}]}` — the
backend's weekly apalis job sends a user's untrained confirmed
`laya_feedback_samples` once >=150 exist — and returns
`{promoted, checkpoint_version, reason, report, smoke}`.

Each call runs local `agent.fit` / `agent.calibrate` on CPU (~34 s, $0 GPU),
writes the checkpoint (`heads.npz` + `calibration.json` + `manifest.json`) to a
staging directory under `LAYA_CHECKPOINT_DIR` (default `./laya-checkpoints`),
verifies the SHA-256 manifest, runs the smoke-classification gate on a held-out
slice, and atomically flips the `current` symlink to the new `versions/vNNNN`
directory. On any failure the previously served checkpoint stays current
(`promoted=false`) — rollback safety. The backend marks rows
`used_in_training = true` only after `promoted=true`.

Env: `LAYA_CHECKPOINT_DIR`, `LAYA_MIN_TRAIN_ROWS` (default 150).
