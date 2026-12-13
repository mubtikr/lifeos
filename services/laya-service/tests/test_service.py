"""Contract, auth, conformal-route and AC proofs for laya-service (TASK-201)."""

import time

import pytest
from conftest import HEADERS, STATES

from main import conformalize

HEADS = {
    "finance_triage": ({"bucket"}, {"impulse_flag"}, set()),
    "screen_telemetry": ({"focus_class"}, {"should_interrupt"}, set()),
    "notification_urgency": (set(), {"wake_system_2"}, {"severity_tier"}),
    "listing_sanitizer": (set(), {"is_installment_or_junk"}, set()),
    "utterance_gatekeeper": ({"segment_type"}, {"worth_remembering"}, {"live_whisper_urgency"}),
}


def classify(client, schema, state=None, payload=None, headers=HEADERS):
    body = {"schema_name": schema, "state": STATES[schema] if state is None else state}
    body.update(payload or {})
    return client.post("/v1/classify", json=body, headers=headers)


def test_health_live_and_ready(client):
    assert client.get("/health/live").json() == {"status": "ok"}
    assert client.get("/health/ready").json()["status"] == "ready"


@pytest.mark.parametrize("headers", [{}, {"X-API-Key": "wrong"}])
def test_auth_rejects_with_problem_details(client, headers):
    response = classify(client, "listing_sanitizer", headers=headers)
    assert response.status_code in (401, 403)
    assert response.headers["content-type"].startswith("application/problem+json")
    assert response.json()["status"] == response.status_code


@pytest.mark.parametrize("schema", sorted(STATES))
def test_typed_contract_for_every_schema(client, schema):
    body = classify(client, schema).json()
    choice, noul, score = HEADS[schema]
    assert body["schema_name"] == schema and body["route"] in ("auto", "review")
    assert body["prediction_set"]
    assert choice <= set(body["choice"]) and noul <= set(body["noul"]) and score <= set(body["score"])
    assert "confidence" not in body


def test_finance_routes_and_links_owned_asset(client):
    state = dict(STATES["finance_triage"],
                 raw_sms_or_wallet_event="Toyota Corolla service at WATANIYA PETROL EGP 450.00")
    body = classify(client, "finance_triage", state, payload={
        "asset_candidates": ["Apartment HOA", "Toyota Corolla 2019"]}).json()
    assert body["route"] == "auto"
    assert body["choice"]["bucket"] == "essential_need"
    assert body["choice"]["asset_id_match"] == "Toyota Corolla 2019"
    assert body["choice"]["asset_expense_type"] == "fuel_petrol"
    assert body["noul"]["impulse_flag"] is False


def test_ambiguous_transaction_routes_review(client):
    state = dict(STATES["finance_triage"], raw_sms_or_wallet_event="POS 0091", merchant="SOMETHING")
    body = classify(client, "finance_triage", state).json()
    assert body["route"] == "review"
    assert len(body["prediction_set"]["bucket"]) > 1


class ConfidentBackend:
    """Simulates an over-confident model: the first option at probability 1.0."""

    calls: list[list[str]] = []

    def predict_batch(self, questions, state, answers):
        ConfidentBackend.calls.append([key for key, *_ in questions])
        return {key: ({options[0]: 1.0} if options else {}, None, None)
                for key, kind, options, prompt in questions}


class ReviewingBackend(ConfidentBackend):
    """Model that returns its own conformal route: engine must forward it."""

    def predict_batch(self, questions, state, answers):
        return {key: ({option: 1.0 / len(options) for option in options}, list(options), "review")
                for key, kind, options, prompt in questions if options}


def test_engine_batches_heads_per_schema():
    ConfidentBackend.calls = []
    engine = __import__("main").Engine(ConfidentBackend())
    engine.classify("utterance_gatekeeper", STATES["utterance_gatekeeper"], [])
    assert len(ConfidentBackend.calls) == 1, "all utterance heads share one forward pass"
    assert set(ConfidentBackend.calls[0]) == {
        "segment_type", "worth_remembering", "live_whisper_urgency"}


def test_engine_trusts_the_models_conformal_route():
    engine = __import__("main").Engine(ReviewingBackend())
    decision = engine.classify("listing_sanitizer", STATES["listing_sanitizer"], [])
    assert decision.route == "review"


def test_candidate_pools_never_leak_into_classification_text():
    """A client that echoes candidates inside state must not defeat the guard."""
    state = dict(STATES["finance_triage"], merchant="ACME SOFTWARE",
                 raw_sms_or_wallet_event="invoice client ACME SOFTWARE EGP 900",
                 asset_candidates=["Apartment HOA"], category_candidates=["Business"])
    engine = __import__("main").Engine(ConfidentBackend())
    decision = engine.classify("finance_triage", state, ["Business"], ["Apartment HOA"])
    assert "asset_id_match" not in decision.choice
    assert decision.route == "review"


def test_live_backend_chooses_only_matching_assets():
    state = dict(STATES["finance_triage"], merchant="WATANIYA PETROL",
                 raw_sms_or_wallet_event="Toyota Corolla service at WATANIYA PETROL EGP 450")
    engine = __import__("main").Engine(ConfidentBackend())
    decision = engine.classify("finance_triage", state, [],
                               ["Apartment HOA", "Toyota Corolla 2019"])
    assert decision.choice["asset_id_match"] == "Toyota Corolla 2019"
    assert decision.choice["asset_expense_type"] == "fuel_petrol"


def test_no_owned_assets_does_not_force_review(client):
    body = classify(client, "finance_triage").json()
    assert body["route"] == "auto"
    assert "asset_id_match" not in body["choice"]
    assert "asset_id_match" not in body["prediction_set"]


def test_ambiguous_asset_match_routes_review_without_linking(client):
    state = dict(STATES["finance_triage"],
                 raw_sms_or_wallet_event="Toyota Corolla service at WATANIYA PETROL EGP 450")
    body = classify(client, "finance_triage", state, {
        "asset_candidates": ["Toyota Corolla 2019", "Toyota Corolla 2020"]}).json()
    assert body["route"] == "review"
    assert "asset_id_match" not in body["choice"]
    assert set(body["prediction_set"]["asset_id_match"]) == {
        "Toyota Corolla 2019", "Toyota Corolla 2020"}


def test_live_backend_cannot_auto_link_unmatched_asset():
    state = dict(STATES["finance_triage"], merchant="ACME SOFTWARE",
                 raw_sms_or_wallet_event="invoice client ACME SOFTWARE EGP 900")
    engine = __import__("main").Engine(ConfidentBackend())
    decision = engine.classify("finance_triage", state, [], ["Apartment HOA"])
    assert "asset_id_match" not in decision.choice
    assert decision.prediction_set["asset_id_match"] == ["Apartment HOA"]
    assert decision.route == "review"


def test_unmatched_asset_never_autolinks(client):
    state = dict(STATES["finance_triage"], merchant="ACME SOFTWARE",
                 raw_sms_or_wallet_event="invoice client ACME SOFTWARE EGP 900")
    body = classify(client, "finance_triage", state,
                    {"asset_candidates": ["Apartment HOA"]}).json()
    assert "asset_id_match" not in body["choice"]
    assert body["prediction_set"]["asset_id_match"] == ["Apartment HOA"]
    assert body["route"] == "review"
    assert "asset_expense_type" not in body["choice"]


def test_asset_heads_gated_on_bucket(client):
    state = dict(STATES["finance_triage"], merchant="NETFLIX",
                 raw_sms_or_wallet_event="Card 4821 used for EGP 120.00 at NETFLIX")
    body = classify(client, "finance_triage", state,
                    {"asset_candidates": ["Apartment HOA", "Toyota Corolla 2019"]}).json()
    assert "asset_id_match" not in body["choice"]


def test_doc04_fixture_semantics(client):
    assert classify(client, "listing_sanitizer").json()["noul"]["is_installment_or_junk"] is True
    utterance = classify(client, "utterance_gatekeeper").json()
    assert utterance["choice"]["segment_type"] == "commitment_by_me"
    assert utterance["noul"]["worth_remembering"] is True
    assert classify(client, "notification_urgency").json()["score"]["severity_tier"] == 3


def test_casual_smalltalk_is_dropped(client):
    state = dict(STATES["utterance_gatekeeper"],
                 transcript_utterance_ar_en="الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟")
    body = classify(client, "utterance_gatekeeper", state).json()
    assert body["choice"]["segment_type"] == "casual_smalltalk"
    assert body["noul"]["worth_remembering"] is False
    assert body["score"]["live_whisper_urgency"] == 0


def test_conformal_rules():
    assert conformalize({"a": 0.9, "b": 0.05, "c": 0.05}, 0.6) == ("auto", ["a"])
    assert conformalize({"a": 0.5, "b": 0.5}, 0.6) == ("review", ["a", "b"])
    assert conformalize({"a": 0.4, "b": 0.6}, 0.95) == ("review", ["b"])


def test_validation_errors_are_rfc7807(client):
    unknown = classify(client, "nope", {})
    assert unknown.status_code == 422
    assert unknown.headers["content-type"].startswith("application/problem+json")
    malformed = client.post("/v1/classify", json={"schema_name": "finance_triage"}, headers=HEADERS)
    assert malformed.status_code == 422
    assert malformed.headers["content-type"].startswith("application/problem+json")
    missing = classify(client, "listing_sanitizer", {})
    assert "Missing state fields" in missing.json()["detail"]


def test_batch_size_one_latency_under_150ms(client):
    """AC 1: Arabic + English batch-size-1 classification under 150 ms.

    Runs unconditionally against the configured backend: mock heuristics in CI,
    the live laya agent on the model host (LAYA_MODEL_BACKEND=laya).
    """
    for sms in ("تم خصم مبلغ 450.00 ج.م لدى WATANIYA PETROL",
                "Card 4821 used for EGP 450.00 at WATANIYA PETROL"):
        started = time.perf_counter()
        response = classify(client, "finance_triage",
                            dict(STATES["finance_triage"], raw_sms_or_wallet_event=sms))
        assert response.status_code == 200
        assert (time.perf_counter() - started) * 1000 < 150
