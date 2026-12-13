# laya-service — Local Laya System 1

Containerized `laya-multilingual` (mmBERT-base) classifier serving the five
typed Laya decision schemas from Doc 04 §2.2 with conformal routing
(`route` = `auto` | `review`). Protected by `LAYA_API_KEY`.

## Endpoints

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/health/live` | — | liveness (process up) |
| GET | `/health/ready` | — | readiness (model backend loaded) |
| POST | `/v1/classify` | `X-API-Key` | batch-size-1 typed classification |

`POST /v1/classify` body: `{ "schema_name": "finance_triage", "state": {…}, "category_candidates": [] }`.
Response: `{ schema_name, choice, noul, score, route, prediction_set }` — consumers gate on
`route`/`prediction_set`, never on a raw confidence number (Doc 04 line 26).

Schemas: `finance_triage`, `screen_telemetry`, `notification_urgency`,
`listing_sanitizer`, `utterance_gatekeeper`.

## Environment

| Variable | Default | Meaning |
|---|---|---|
| `LAYA_API_KEY` | — (required) | Shared key required on `X-API-Key` |
| `LAYA_MODEL_BACKEND` | `mock` | `mock` (deterministic heuristics) or `transformers` (live mmBERT) |
| `LAYA_MODEL_ID` | `convaiinnovations/laya-multilingual` | HF model for the live backend |
| `LAYA_CONFORMAL_THRESHOLD` | `0.60` | Calibrated set threshold for `route` |
| `LAYA_TORCH_THREADS` | `8` | CPU threads for live inference |
| `LAYA_UDS_PATH` | unset | When set, uvicorn serves the Unix socket instead of TCP |
| `PORT` | `8000` | TCP port when no Unix socket is configured |

Operators add `LAYA_API_KEY` beside `LAYA_SERVICE_URL` in `deploy/lifeos.env.example`
(the Rust client reads both). The live backend requires the optional
`transformers`/`torch` extras (`requirements.txt` comments).

## Tests

```sh
python -m pytest tests -q                          # mock backend, fast
LAYA_LIVE_MODEL=1 python -m pytest tests -q        # adds the <150ms live latency check
```
