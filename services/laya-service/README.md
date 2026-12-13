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
`LAYA_MODEL_ID`, `LAYA_CONFORMAL_THRESHOLD` (0.60), `LAYA_TORCH_THREADS` (8),
`LAYA_UDS_PATH` (Unix socket instead of TCP `:8000`). Operators add `LAYA_API_KEY`
beside `LAYA_SERVICE_URL` in `deploy/lifeos.env.example`.

Tests: `pip install -r requirements-dev.txt && python -m pytest tests -q`; the same
suite measures the <150 ms budget against the laya agent when
`LAYA_MODEL_BACKEND=laya` on the model host (the `laya[serve]` runtime is in
`requirements.txt`).
