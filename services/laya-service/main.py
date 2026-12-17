"""Laya System 1 inference service (TASK-201).

Containerized laya-multilingual (mmBERT-base) HTTP/Unix-socket service protected
by LAYA_API_KEY, serving the five typed decision schemas and conformal routing
from Doc 04 §2.2. The earlier stub's "ships with TASK-405" note was wrong.
"""

from __future__ import annotations

import hmac
import os
from typing import Any

from fastapi import Depends, FastAPI, Header, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

from embeddings import EMBEDDING_DIM, build_embedder
from training import build_training_pipeline

BUCKETS = ("essential_need", "business_investment", "self_growth", "charity_family",
           "lifestyle_want", "internal_transfer", "debt_reimbursable")
FOCUS = ("highlight_aligned", "job_work", "private_venture", "learning_research",
         "communication", "drift_distraction")
SEGMENTS = ("meeting_decision", "commitment_by_me", "commitment_to_me", "idea_second_brain",
            "people_insight", "family_moment", "casual_smalltalk", "noise_ignore")
ASSET = ("fuel_petrol", "routine_maintenance", "unplanned_repair", "insurance_licensing",
         "hoa_utilities")
TIERS = ("0", "1", "2", "3")

# (key, kind, options, options_ref, prompt) — option lists verbatim Doc 04 §2.2.
SCHEMAS: dict[str, dict] = {
    "finance_triage": {
        "state": ("raw_sms_or_wallet_event", "merchant", "amount_egp", "hour_of_day",
                  "energy_readiness", "daily_drift_minutes", "active_season"),
        "questions": (
            ("bucket", "choice", BUCKETS, None, "Spending bucket?"),
            ("impulse_flag", "noul", (), None, "Impulse or late-night spend?"),
            ("asset_id_match", "choice", (), "asset_candidates", "Owned asset?"),
            ("asset_expense_type", "choice", ASSET, None, "Asset expense type?"),
            ("primary_category_label", "choice", (), "category_candidates", "Life category?"),
        ),
    },
    "screen_telemetry": {
        "state": ("app_name", "window_title", "browser_domain", "active_highlight_title",
                  "laser_mode_active", "minutes_in_app"),
        "questions": (
            ("focus_class", "choice", FOCUS, None, "Focus class?"),
            ("should_interrupt", "noul", (), None, "Pattern interrupt now?"),
        ),
    },
    "notification_urgency": {
        "state": ("event_type", "metric_delta", "baseline", "active_mode",
                  "prayer_proximity_min", "recent_alerts_count_2h"),
        "questions": (
            ("severity_tier", "score", TIERS, None, "Interruption tier 0-3?"),
            ("wake_system_2", "noul", (), None, "Deep reasoning needed?"),
        ),
    },
    "listing_sanitizer": {
        "state": ("listing_title", "listing_description", "raw_price_egp", "platform",
                  "asset_category"),
        "questions": (
            ("is_installment_or_junk", "noul", (), None, "Installment, rental or junk listing?"),
        ),
    },
    "utterance_gatekeeper": {
        "state": ("transcript_utterance_ar_en", "speaker_role_or_id", "source_modality",
                  "active_meeting_title", "prayer_or_private_zone", "visual_scene_tags"),
        "questions": (
            ("segment_type", "choice", SEGMENTS, None, "Segment type?"),
            ("worth_remembering", "noul", (), None, "Worth remembering?"),
            ("live_whisper_urgency", "score", TIERS, None, "Live whisper urgency 0-3?"),
        ),
    },
}

KEYWORDS: dict[str, tuple[tuple[str, str], ...]] = {
    "bucket": (("fuel|petrol|بنزين|uber|careem", "essential_need"),
               ("udemy|coursera|course|book|كورس|كتاب", "self_growth"),
               ("charity|sadaqa|صدقة|زكاة|تبرع", "charity_family"),
               ("transfer|instapay|تحويل|محفظة", "internal_transfer"),
               ("debt|loan|دين|قرض|reimburs", "debt_reimbursable"),
               ("invoice|client|business|company|شركة", "business_investment")),
    "asset_expense_type": (("fuel|petrol|بنزين", "fuel_petrol"),
                           ("oil|service|mechanic|صيانة", "routine_maintenance"),
                           ("repair|breakdown|إصلاح|عطل", "unplanned_repair"),
                           ("insurance|licen|ترخيص|تأمين", "insurance_licensing"),
                           ("hoa|building|utilit|عقار|كهربا", "hoa_utilities")),
    "focus_class": (("youtube|instagram|tiktok|facebook|twitter|netflix|reddit", "drift_distraction"),
                    ("slack|teams|mail|outlook|gmail|zoom", "communication"),
                    ("udemy|coursera|docs|notion|arxiv|research|book", "learning_research"),
                    ("xcode|github|figma|terminal|code", "private_venture"),
                    ("jira|excel|sheets|work|office", "job_work")),
    "segment_type": (("هبعتلك|i will send|i'll send|هابعته|promise|وعد", "commitment_by_me"),
                     ("هيتبعت|will send you|said she|said he|هتقولي", "commitment_to_me"),
                     ("قرار|decision|agreed|اتفقنا", "meeting_decision"),
                     ("فكرة|idea|brainstorm", "idea_second_brain"),
                     ("الجو|شاي|قهوة|weather|coffee|lunch", "casual_smalltalk")),
    "severity_tier": (("anomaly|critical|faint|chest|emergency|fraud|outage", "3"),
                      ("missed|overdue|warning|conflict|breach", "2"),
                      ("digest|summary|weekly|routine", "1")),
}
CONTEXT_KEYS = {"active_season", "active_meeting_title", "speaker_role_or_id", "source_modality",
                "platform", "asset_category", "visual_scene_tags", "active_mode",
                "category_candidates", "asset_candidates"}
JUNK = ("مقدم", "قسط", "down payment", "installment", "rent", "إيجار", "ايجار")
BILLABLE = {"essential_need", "business_investment"}


class ClassifyRequest(BaseModel):
    """Batch-size-1 classification payload."""

    schema_name: str
    state: dict[str, Any]
    category_candidates: list[str] = Field(default_factory=list)
    asset_candidates: list[str] = Field(default_factory=list)


class LayaDecision(BaseModel):
    """Typed answers plus the conformal route (no raw confidence is exposed)."""

    schema_name: str
    choice: dict[str, str] = Field(default_factory=dict)
    noul: dict[str, bool] = Field(default_factory=dict)
    score: dict[str, int] = Field(default_factory=dict)
    route: str = "review"
    prediction_set: dict[str, list[str]] = Field(default_factory=dict)


def conformalize(probs: dict[str, float], threshold: float) -> tuple[str, list[str]]:
    """Single-label set above threshold → auto; anything else → review."""
    total = sum(probs.values()) or 1.0
    normalized = {label: prob / total for label, prob in probs.items()}
    labels = sorted(label for label, prob in normalized.items() if prob >= threshold)
    if len(labels) == 1:
        return "auto", labels
    if not labels:
        top = max(normalized.values())
        labels = sorted(label for label, prob in normalized.items() if prob == top)
    return "review", labels


def _text(state: dict[str, Any]) -> str:
    return " ".join(str(v) for k, v in state.items() if k not in CONTEXT_KEYS).lower()


def _match(key: str, kind: str, text: str, state: dict[str, Any], answers: dict[str, str],
           options: list[str] | None = None) -> str | None:
    if key == "asset_id_match":
        for candidate in options or []:
            if any(word in text for word in str(candidate).lower().split() if len(word) > 3):
                return candidate
        return None
    for pattern, label in KEYWORDS.get(key, ()):
        if any(word in text for word in pattern.split("|")):
            return label
    highlight = str(state.get("active_highlight_title") or "").lower()
    if key == "focus_class" and highlight and highlight in str(state.get("window_title") or "").lower():
        return "highlight_aligned"
    if key == "impulse_flag":
        return "true" if state.get("hour_of_day") in (23, 0, 1, 2, 3, 4) or "impulse" in text else "false"
    if key == "should_interrupt":
        return "true" if "drift_distraction" in answers.values() else "false"
    if key == "wake_system_2":
        return "true" if int(answers.get("severity_tier", "0")) >= 2 else "false"
    if key == "is_installment_or_junk":
        price = str(state.get("raw_price_egp") or "").strip()
        return "true" if price in {"0", "0.0", "1", "1.0", "123456"} else (
            "true" if any(word in text for word in JUNK) else "false")
    if key == "worth_remembering":
        segment = answers.get("segment_type", "")
        return "false" if segment in {"casual_smalltalk", "noise_ignore", ""} else "true"
    if key == "live_whisper_urgency":
        return "2" if answers.get("worth_remembering") == "true" else "0"
    return None


def _probs(kind: str, options: list[str], matched: str | None) -> dict[str, float]:
    if not options:
        return {}
    if kind == "noul" and matched is None:
        return {o: (0.9 if o == "false" else 0.1) for o in options}
    if matched in options:
        rest = 0.1 / max(len(options) - 1, 1)
        return {o: (0.9 if o == matched else rest) for o in options}
    return {o: 1.0 / len(options) for o in options}


class MockBackend:
    """Deterministic heuristic backend for tests and offline development."""

    def predict_batch(self, questions: list[tuple], state: dict[str, Any],
                      answers: dict[str, str]) -> dict[str, tuple]:
        results, local = {}, dict(answers)
        text = _text(state)
        for key, kind, options, _prompt in questions:
            matched = _match(key, kind, text, state, local, options)
            probs = {} if key == "asset_id_match" and matched is None else _probs(kind, options, matched)
            results[key] = (probs, None, None)
            if probs:
                local[key] = max(probs, key=probs.get)
        return results


class AgentBackend:
    """Live laya[serve] engine via the ``laya`` package (Doc 04 §2.1).

    laya returns calibrated probabilities plus its own conformal
    ``prediction_set`` and ``route``; the route is forwarded untouched so
    routing never depends on a hand-picked confidence threshold.
    """

    def __init__(self) -> None:
        import laya

        model_id = os.environ.get("LAYA_MODEL_ID", "convaiinnovations/laya-multilingual")
        self._agent = laya.Agent(model_id)

    def predict_batch(self, questions: list[tuple], state: dict[str, Any],
                      answers: dict[str, str]) -> dict[str, tuple]:
        """One forward pass for every head in the group (Doc 04 §2.1(1))."""
        payload: dict[str, Any] = {}
        for key, kind, options, prompt in questions:
            question: dict[str, Any] = {"type": kind, "instructions": prompt}
            if options and kind == "choice":
                question["criteria"] = {option: option.replace("_", " ") for option in options}
            elif options:
                question["criteria"] = list(options)
            payload[key] = question
        answers_out = self._agent.predict(state, payload)["answers"]
        results = {}
        for key, kind, options, _prompt in questions:
            answer = answers_out.get(key, {})
            if kind == "noul":
                yes = float(answer.get("noul", 0.0))
                probs = {"true": yes, "false": max(0.0, 1.0 - yes)}
            else:
                probs = {option: float(prob)
                         for option, prob in (answer.get("probabilities") or {}).items()
                         if option in options}
            prediction_set = answer.get("prediction_set")
            results[key] = (probs, list(prediction_set) if prediction_set else None, answer.get("route"))
        return results


class Engine:
    """Runs every typed head for a schema in batched conformal decisions."""

    ASSET_KEYS = {"asset_id_match", "asset_expense_type"}

    def __init__(self, backend: MockBackend | AgentBackend) -> None:
        self._backend = backend
        self._threshold = float(os.environ.get("LAYA_CONFORMAL_THRESHOLD", "0.6"))

    def classify(self, schema_name: str, state: dict[str, Any], candidates: list[str],
                 assets: list[str] | None = None) -> LayaDecision:
        pools = {"category_candidates": candidates, "asset_candidates": assets or []}
        prompt_state = {k: state[k] for k in SCHEMAS[schema_name]["state"] if k in state}
        text = _text(prompt_state)
        specs = {}
        for key, kind, options, options_ref, prompt in SCHEMAS[schema_name]["questions"]:
            choices = list(pools[options_ref]) if options_ref else (
                list(options) or (["true", "false"] if kind == "noul" else []))
            specs[key] = (key, kind, choices, prompt)
        decision, routes, answers = LayaDecision(schema_name=schema_name), [], {}

        def run(keys: list[str]) -> None:
            group = [specs[key] for key in keys if key in specs]
            if not group:
                return
            results = self._backend.predict_batch(group, prompt_state, answers)
            for key, kind, choices, _prompt in group:
                probs, model_set, model_route = results.get(key, ({}, None, None))
                if not probs:
                    continue
                if model_route is not None:
                    route = "auto" if model_route == "auto" else "review"
                    prediction_set = model_set or sorted(probs)
                else:
                    route, prediction_set = conformalize(probs, self._threshold)
                routes.append(route)
                decision.prediction_set[key] = prediction_set
                winner = max(probs, key=probs.get)
                answers[key] = winner
                if key == "bucket":
                    answers["_bucket_route"] = route
                if kind == "choice":
                    decision.choice[key] = winner
                elif kind == "noul":
                    decision.noul[key] = winner == "true"
                else:
                    decision.score[key] = int(winner)

        run([key for key in specs if key not in self.ASSET_KEYS])
        if "asset_id_match" in specs and (
                answers.get("_bucket_route") == "auto" and answers.get("bucket") in BILLABLE):
            matched = [c for c in pools["asset_candidates"]
                       if any(w in text for w in str(c).lower().split() if len(w) > 3)]
            if not pools["asset_candidates"]:
                pass  # no owned assets linked: no asset heads, no routing impact
            elif len(matched) == 1:
                specs["asset_id_match"] = ("asset_id_match", "choice", matched, "Owned asset?")
                run(["asset_id_match", "asset_expense_type"])
            elif matched:
                routes.append("review")
                decision.prediction_set["asset_id_match"] = matched
            else:
                routes.append("review")
                decision.prediction_set["asset_id_match"] = list(pools["asset_candidates"])
        decision.route = "auto" if routes and all(r == "auto" for r in routes) else "review"
        return decision


def build_engine() -> Engine:
    """mock (default) or the live laya agent (LAYA_MODEL_BACKEND=laya)."""
    live = os.environ.get("LAYA_MODEL_BACKEND", "mock").lower() == "laya"
    return Engine(AgentBackend() if live else MockBackend())


class EmbedRequest(BaseModel):
    """Batch of texts for the local 1024-dim embedding worker."""

    inputs: list[str] = Field(min_length=1, max_length=64)


class EmbedResponse(BaseModel):
    """One 1024-dim vector per input, preserving order."""

    model: str
    dim: int
    embeddings: list[list[float]]


class TrainRow(BaseModel):
    """One confirmed feedback row from `laya_feedback_samples` (TASK-405)."""

    schema_name: str
    state_json: dict[str, Any]
    predicted_label: str | None = None
    confirmed_label: str | None = None


class TrainRequest(BaseModel):
    """Weekly local fine-tuning batch (>=150 confirmed rows expected)."""

    rows: list[TrainRow] = Field(min_length=1)


class TrainResponse(BaseModel):
    """Outcome of one fit/calibrate/smoke/promote pass."""

    promoted: bool
    checkpoint_version: str | None = None
    reason: str | None = None
    report: dict[str, Any] = Field(default_factory=dict)
    smoke: dict[str, Any] = Field(default_factory=dict)


app = FastAPI(title="LifeOS Laya System 1", version="1.0.0")
engine: Engine = build_engine()
embedder = build_embedder()
training_pipeline = build_training_pipeline()


def require_api_key(x_api_key: str | None = Header(default=None, alias="X-API-Key")) -> None:
    """Auth dependency; fails closed when no key is configured."""
    expected = os.environ.get("LAYA_API_KEY", "")
    if not expected:
        raise HTTPException(status_code=401, detail="LAYA_API_KEY is not configured")
    if x_api_key is None or not hmac.compare_digest(x_api_key, expected):
        raise HTTPException(status_code=403, detail="Invalid or missing X-API-Key")


def _problem(status: int, detail: str) -> JSONResponse:
    return JSONResponse({
        "type": "about:blank", "title": "Laya service error", "status": status,
        "detail": detail, "code": "laya_request_invalid" if status < 500 else "laya_unavailable",
    }, status_code=status, media_type="application/problem+json")


@app.exception_handler(HTTPException)
async def problem(_: Request, exc: HTTPException) -> JSONResponse:
    """RFC 7807 Problem Details (Doc 06 §2.3)."""
    return _problem(exc.status_code, str(exc.detail))


@app.exception_handler(RequestValidationError)
async def invalid(_: Request, exc: RequestValidationError) -> JSONResponse:
    """Malformed bodies also return a Problem Details envelope."""
    return _problem(422, str(exc.errors()))


@app.get("/health/live")
async def live() -> dict[str, str]:
    """Liveness."""
    return {"status": "ok"}


@app.get("/health/ready")
async def ready() -> JSONResponse:
    """Readiness (reports the serving calibration checkpoint when present)."""
    return JSONResponse({
        "status": "ready",
        "backend": os.environ.get("LAYA_MODEL_BACKEND", "mock"),
        "checkpoint": training_pipeline.current_version,
    })


@app.post("/v1/classify", dependencies=[Depends(require_api_key)])
def classify(payload: ClassifyRequest) -> LayaDecision:
    """Evaluates one Arabic/English payload and returns a typed decision."""
    spec = SCHEMAS.get(payload.schema_name)
    if spec is None:
        raise HTTPException(status_code=422, detail=f"Unknown schema: {payload.schema_name}")
    missing = [field for field in spec["state"] if field not in payload.state]
    if missing:
        raise HTTPException(status_code=422, detail=f"Missing state fields: {', '.join(missing)}")
    return engine.classify(payload.schema_name, payload.state, payload.category_candidates,
                           payload.asset_candidates)


@app.post("/v1/train", dependencies=[Depends(require_api_key)])
def train(payload: TrainRequest) -> TrainResponse:
    """Weekly local Laya CPU fine-tuning + conformal calibration (TASK-405).

    Runs ``agent.fit`` / ``agent.calibrate`` on CPU (~34s, $0 GPU), verifies
    the checkpoint manifest, smoke-classifies a held-out slice, and atomically
    promotes the calibrated checkpoint. On any failure the previously served
    checkpoint stays active and ``promoted`` is false.
    """
    rows = [row.model_dump() for row in payload.rows]
    return TrainResponse(**training_pipeline.train(rows))


@app.post("/v1/embed", dependencies=[Depends(require_api_key)])
def embed(payload: EmbedRequest) -> EmbedResponse:
    """Embeds a batch of Arabic/English texts with the local ONNX worker."""
    if any(not item.strip() for item in payload.inputs):
        raise HTTPException(status_code=422, detail="inputs must not contain empty text")
    try:
        vectors = embedder.embed(payload.inputs)
    except Exception as error:  # local model files/deps unavailable -> calm 503
        raise HTTPException(
            status_code=503, detail=f"embedding backend unavailable: {error}"
        ) from error
    if len(vectors) != len(payload.inputs) or any(len(v) != EMBEDDING_DIM for v in vectors):
        raise HTTPException(status_code=503, detail="embedding backend returned invalid vectors")
    return EmbedResponse(model=embedder.model_name, dim=EMBEDDING_DIM, embeddings=vectors)


if __name__ == "__main__":
    import uvicorn

    if uds := os.environ.get("LAYA_UDS_PATH"):
        uvicorn.run(app, uds=uds)
    else:
        uvicorn.run(app, host="0.0.0.0", port=int(os.environ.get("PORT", "8000")))  # noqa: S104
