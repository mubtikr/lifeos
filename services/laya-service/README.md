# laya-service — Local Laya System 1

Containerized `laya-multilingual` (mmBERT-base) classifier serving the five typed
Laya decision schemas from Doc 04 §2.2 with conformal routing (`route` =
`auto` | `review`), protected by `LAYA_API_KEY`.

`POST /v1/classify` (header `X-API-Key`) takes `{schema_name, state, category_candidates, asset_candidates}`
and returns `{schema_name, choice, noul, score, route, prediction_set}` — consumers gate on
`route`/`prediction_set`, never on raw confidence (Doc 04 line 26). Schemas:
`finance_triage`, `screen_telemetry`, `notification_urgency`, `listing_sanitizer`,
`utterance_gatekeeper`. `GET /health/live` and `/health/ready` are unauthenticated.

| Env | Default | Meaning |
|---|---|---|
| `LAYA_API_KEY` | — (required) | Shared key on `X-API-Key` |
| `LAYA_MODEL_BACKEND` | `mock` | `mock` heuristics or `transformers` (live mmBERT) |
| `LAYA_MODEL_ID` | `convaiinnovations/laya-multilingual` | HF model for the live backend |
| `LAYA_CONFORMAL_THRESHOLD` | `0.60` | Calibrated set threshold |
| `LAYA_TORCH_THREADS` | `8` | CPU threads for live inference |
| `LAYA_UDS_PATH` | unset | Serve a Unix socket instead of TCP `:8000` |

Operators add `LAYA_API_KEY` beside `LAYA_SERVICE_URL` in `deploy/lifeos.env.example`.
Tests: `python -m pytest tests -q` (mock) — the same suite measures the <150 ms
budget against mmBERT when `LAYA_MODEL_BACKEND=transformers` on the model host.
