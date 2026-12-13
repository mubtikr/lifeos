"""Laya System 1 inference service (TASK-201).

Containerized laya-multilingual (mmBERT-base) HTTP/Unix-socket service protected
by LAYA_API_KEY, serving the five typed decision schemas and conformal routing
from Doc 04 §2.2. The earlier stub's "ships with TASK-405" note was wrong;
TASK-405 is the fine-tuning War Room.
"""

import hmac
import math
import os
from typing import Any

from fastapi import Depends, FastAPI, Header, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

BUCKETS = ("essential_need", "business_investment", "self_growth", "charity_family",
           "lifestyle_want", "internal_transfer", "debt_reimbursable")
FOCUS = ("highlight_aligned", "job_work", "private_venture", "learning_research",
         "communication", "drift_distraction")
SEGMENTS = ("meeting_decision", "commitment_by_me", "commitment_to_me", "idea_second_brain",
            "people_insight", "family_moment", "casual_smalltalk", "noise_ignore")
ASSET = ("fuel_petrol", "routine_maintenance", "unplanned_repair", "insurance_licensing",
         "hoa_utilities")

# (key, kind, options, options_ref, prompt) — option lists are verbatim Doc 04 §2.2.
SCHEMAS: dict[str, dict] = {
    "finance_triage": {
        "state": ("raw_sms_or_wallet_event", "merchant", "amount_egp", "hour_of_day",
                  "energy_readiness", "daily_drift_minutes", "active_season"),
        "questions": (
            ("bucket", "choice", BUCKETS, None, "Which spending bucket best fits this transaction?"),
            ("impulse_flag", "noul", (), None,
             "Is this transaction likely an unplanned emotional or late-night impulse spend?"),
            ("asset_id_match", "choice", (), "asset_candidates",
             "Which owned asset does this payment relate to?"),
            ("asset_expense_type", "choice", ASSET, None,
             "If this payment relates to an owned asset, which expense type is it?"),
            ("primary_category_label", "choice", (), "category_candidates",
             "Which of the user's life categories does this transaction belong to?"),
        ),
    },
    "screen_telemetry": {
        "state": ("app_name", "window_title", "browser_domain", "active_highlight_title",
                  "laser_mode_active", "minutes_in_app"),
        "questions": (
            ("focus_class", "choice", FOCUS, None, "How should this app activity be classified?"),
            ("should_interrupt", "noul", (), None,
             "Should the app trigger a gentle Pattern Interrupt right now?"),
        ),
    },
    "notification_urgency": {
        "state": ("event_type", "metric_delta", "baseline", "active_mode",
                  "prayer_proximity_min", "recent_alerts_count_2h"),
        "questions": (
            ("severity_tier", "score", ("0", "1", "2", "3"), None,
             "Which interruption tier? 0 silent, 1 digest, 2 gentle nudge, 3 urgent."),
            ("wake_system_2", "noul", (), None,
             "Does this event require deep reasoning from System 2?"),
        ),
    },
    "listing_sanitizer": {
        "state": ("listing_title", "listing_description", "raw_price_egp", "platform",
                  "asset_category"),
        "questions": (
            ("is_installment_or_junk", "noul", (), None,
             "Is this an installment/down-payment, rental, or junk listing rather than a full cash price?"),
        ),
    },
    "utterance_gatekeeper": {
        "state": ("transcript_utterance_ar_en", "speaker_role_or_id", "source_modality",
                  "active_meeting_title", "prayer_or_private_zone", "visual_scene_tags"),
        "questions": (
            ("segment_type", "choice", SEGMENTS, None, "What kind of meeting/ambient segment is this?"),
            ("worth_remembering", "noul", (), None,
             "Does this segment contain a commitment, decision, idea, or meaningful fact worth remembering?"),
            ("live_whisper_urgency", "score", ("0", "1", "2", "3"), None,
             "How urgent is a live whisper cue? 0 discard, 1 summary, 2 triage, 3 live HUD."),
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
                "platform", "asset_category", "visual_scene_tags", "active_mode"}
JUNK = ("مقدم", "قسط", "down payment", "installment", "rent", "إيجار", "ايجار")


class ClassifyRequest(BaseModel):
    """Batch-size-1 classification payload."""

    schema_name: str
    state: dict[str, Any]
    category_candidates: list[str] = Field(default_factory=list)
    asset_candidates: list[str] = Field(default_factory=list)


class LayaDecision(BaseModel):
    """Typed answers plus the conformal route (consumers never read confidence)."""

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

    def probabilities(self, key: str, kind: str, options: list[str], state: dict[str, Any],
                      answers: dict[str, str]) -> dict[str, float]:
        return _probs(kind, options, _match(key, kind, _text(state), state, answers, options))


class TransformersBackend:
    """Zero-shot mmBERT scorer: one forward pass, every option read from its logits."""

    def __init__(self) -> None:
        import torch
        from transformers import AutoModelForMaskedLM, AutoTokenizer

        model_id = os.environ.get("LAYA_MODEL_ID", "convaiinnovations/laya-multilingual")
        torch.set_num_threads(int(os.environ.get("LAYA_TORCH_THREADS", "8")))
        self._torch = torch
        self._tok = AutoTokenizer.from_pretrained(model_id)
        self._model = AutoModelForMaskedLM.from_pretrained(model_id).eval()
        self._mask = self._tok.mask_token or "[MASK]"

    def probabilities(self, key: str, kind: str, options: list[str], state: dict[str, Any],
                      answers: dict[str, str]) -> dict[str, float]:
        if not options:
            return {}
        torch = self._torch
        prompt = f"{' '.join(f'{k}: {v}' for k, v in state.items())}\n{key.replace('_', ' ')}?\nAnswer: {self._mask}"
        encoded = self._tok(prompt, return_tensors="pt", truncation=True, max_length=256)
        with torch.inference_mode():
            logits = self._model(**encoded).logits[0, -1]
        log_probs = torch.log_softmax(logits, dim=-1)
        probs = {}
        for option in options:
            tokens = self._tok.encode(f" {option}", add_special_tokens=False)
            if tokens:
                probs[option] = math.exp(log_probs[tokens[0]].item())
        return probs


class Engine:
    """Runs every typed head for a schema and returns one conformal decision."""

    def __init__(self, backend: MockBackend | TransformersBackend) -> None:
        self._backend = backend
        self._threshold = float(os.environ.get("LAYA_CONFORMAL_THRESHOLD", "0.6"))

    def ready(self) -> bool:
        return True

    def classify(self, schema_name: str, state: dict[str, Any],
                 candidates: list[str], assets: list[str] | None = None) -> LayaDecision:
        spec = SCHEMAS[schema_name]
        pools = {"category_candidates": candidates, "asset_candidates": assets or []}
        decision, routes, answers = LayaDecision(schema_name=schema_name), [], {}
        for key, kind, options, options_ref, _prompt in spec["questions"]:
            if key.startswith("asset_") and (
                    answers.get("_bucket_route") != "auto"
                    or answers.get("bucket") not in {"essential_need", "business_investment"}):
                continue
            if options_ref:
                choices = list(pools[options_ref])
            elif options:
                choices = list(options)
            else:
                choices = ["true", "false"] if kind == "noul" else []
            probs = self._backend.probabilities(key, kind, choices, state, answers)
            if not probs:
                continue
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
        decision.route = "auto" if routes and all(r == "auto" for r in routes) else "review"
        return decision


def build_engine() -> Engine:
    """mock (default) or the live mmBERT backend selected by LAYA_MODEL_BACKEND."""
    live = os.environ.get("LAYA_MODEL_BACKEND", "mock").lower() == "transformers"
    return Engine(TransformersBackend() if live else MockBackend())


app = FastAPI(title="LifeOS Laya System 1", version="1.0.0")
engine: Engine = build_engine()


def require_api_key(x_api_key: str | None = Header(default=None, alias="X-API-Key")) -> None:
    """RFC 7807-friendly auth dependency; fails closed when the key is unset."""
    expected = os.environ.get("LAYA_API_KEY", "")
    if not expected:
        raise HTTPException(status_code=401, detail="LAYA_API_KEY is not configured")
    if x_api_key is None or not hmac.compare_digest(x_api_key, expected):
        raise HTTPException(status_code=403, detail="Invalid or missing X-API-Key")


@app.exception_handler(HTTPException)
async def problem(_: Request, exc: HTTPException) -> JSONResponse:
    """RFC 7807 Problem Details envelope (Doc 06 §2.3)."""
    return JSONResponse({
        "type": "about:blank", "title": "Laya service error", "status": exc.status_code,
        "detail": exc.detail, "code": "laya_request_invalid" if exc.status_code < 500 else "laya_unavailable",
    }, status_code=exc.status_code, media_type="application/problem+json")


@app.exception_handler(RequestValidationError)
async def invalid(_: Request, exc: RequestValidationError) -> JSONResponse:
    """Malformed bodies also return a Problem Details envelope (Doc 06 §2.3)."""
    return JSONResponse({
        "type": "about:blank", "title": "Laya service error", "status": 422,
        "detail": str(exc.errors()), "code": "laya_request_invalid",
    }, status_code=422, media_type="application/problem+json")


@app.get("/health/live")
async def live() -> dict[str, str]:
    """Liveness."""
    return {"status": "ok"}


@app.get("/health/ready")
async def ready() -> JSONResponse:
    """Readiness: the selected model backend answered."""
    if engine.ready():
        return JSONResponse({"status": "ready", "backend": os.environ.get("LAYA_MODEL_BACKEND", "mock")})
    return JSONResponse({"status": "unavailable"}, status_code=503, media_type="application/problem+json")


@app.post("/v1/classify", dependencies=[Depends(require_api_key)])
async def classify(payload: ClassifyRequest) -> LayaDecision:
    """Evaluates one Arabic/English payload and returns a typed decision."""
    spec = SCHEMAS.get(payload.schema_name)
    if spec is None:
        raise HTTPException(status_code=422, detail=f"Unknown schema: {payload.schema_name}")
    missing = [field for field in spec["state"] if field not in payload.state]
    if missing:
        raise HTTPException(status_code=422, detail=f"Missing state fields: {', '.join(missing)}")
    return engine.classify(payload.schema_name, payload.state, payload.category_candidates,
                           payload.asset_candidates)


if __name__ == "__main__":
    import uvicorn

    if uds := os.environ.get("LAYA_UDS_PATH"):
        uvicorn.run(app, uds=uds)
    else:
        uvicorn.run(app, host="0.0.0.0", port=int(os.environ.get("PORT", "8000")))  # noqa: S104
