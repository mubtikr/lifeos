"""AC1 proofs for weekly Laya CPU fine-tuning + conformal calibration (TASK-405)."""

from pathlib import Path

import pytest

import main
from conftest import HEADERS, STATES
from training import (
    MockTrainingBackend,
    TrainingError,
    TrainingPipeline,
    verify_manifest,
)


def make_rows(count: int = 150, schema: str = "finance_triage") -> list[dict]:
    return [
        {
            "schema_name": schema,
            "state_json": dict(STATES[schema], merchant=f"MERCHANT {index}")
            if schema == "finance_triage"
            else dict(STATES[schema]),
            "predicted_label": "lifestyle_want",
            "confirmed_label": "essential_need",
        }
        for index in range(count)
    ]


def test_below_150_rows_never_writes_or_promotes(tmp_path: Path):
    pipeline = TrainingPipeline(tmp_path)
    outcome = pipeline.train(make_rows(149))
    assert outcome["promoted"] is False
    assert outcome["reason"] == "insufficient_rows:149<150"
    assert outcome["smoke"] == {"passed": False, "checked": 0}
    assert not (tmp_path / "versions").exists()
    assert not (tmp_path / "current").exists()
    assert pipeline.current_version is None


def test_150_rows_promote_verified_checkpoint_after_smoke(tmp_path: Path):
    pipeline = TrainingPipeline(tmp_path)
    outcome = pipeline.train(make_rows(150))
    assert outcome["promoted"] is True, outcome
    assert outcome["checkpoint_version"] == "v0001"
    assert outcome["reason"] is None
    assert outcome["smoke"]["passed"] is True
    assert outcome["smoke"]["checked"] >= 1
    # The smoke rows are held out: train rows + smoke rows = all 150 rows.
    assert outcome["report"]["n_fit"] == 140
    assert outcome["smoke"]["checked"] == 10
    assert outcome["report"]["n_fit"] + outcome["smoke"]["checked"] == 150
    assert outcome["report"]["serving"] == ["finance_triage"]
    # Manifest hash verification passes on the promoted checkpoint.
    current = pipeline.current_checkpoint()
    assert current is not None and current.name == "v0001"
    verify_manifest(current)
    assert (current / "heads.json").is_file()
    assert (current / "calibration.json").is_file()
    assert pipeline.current_version == "v0001"


def test_smoke_failure_rolls_back_and_keeps_previous_checkpoint(tmp_path: Path):
    healthy = TrainingPipeline(tmp_path)
    first = healthy.train(make_rows(150))
    assert first["promoted"] is True
    original_dir = healthy.current_checkpoint()
    assert original_dir is not None
    original_manifest = (original_dir / "manifest.json").read_text()

    # A poisoned candidate fails the smoke gate before promotion.
    poisonous = TrainingPipeline(tmp_path, training_backend=MockTrainingBackend(poison_smoke=True))
    failed = poisonous.train(make_rows(150))
    assert failed["promoted"] is False
    assert failed["reason"] == "smoke_failed"
    assert failed["smoke"]["passed"] is False
    # Rollback safety: `current` still points at the previous checkpoint, which
    # is intact and still verified; no staging directory leaked.
    assert poisonous.current_version == "v0001"
    assert poisonous.current_checkpoint() == original_dir
    assert (original_dir / "manifest.json").read_text() == original_manifest
    verify_manifest(original_dir)
    assert not list(tmp_path.glob("staging-*"))
    assert [entry.name for entry in (tmp_path / "versions").iterdir()] == ["v0001"]


def test_tampered_checkpoint_fails_manifest_verification(tmp_path: Path):
    pipeline = TrainingPipeline(tmp_path)
    assert pipeline.train(make_rows(150))["promoted"] is True
    current = pipeline.current_checkpoint()
    assert current is not None
    (current / "calibration.json").write_text("{\"tampered\": true}")
    with pytest.raises(TrainingError, match="hash mismatch"):
        verify_manifest(current)


def test_invalid_schema_rows_are_rejected_without_promotion(tmp_path: Path):
    rows = make_rows(150)
    rows[0]["schema_name"] = "unknown_schema"
    outcome = TrainingPipeline(tmp_path).train(rows)
    assert outcome["promoted"] is False
    assert outcome["reason"].startswith("invalid_request:")
    assert not (tmp_path / "current").exists()


def test_sequential_promotions_flip_current_atomically_and_keep_history(tmp_path: Path):
    pipeline = TrainingPipeline(tmp_path)
    assert pipeline.train(make_rows(150))["checkpoint_version"] == "v0001"
    second = pipeline.train(make_rows(150))
    assert second["promoted"] is True
    assert second["checkpoint_version"] == "v0002"
    assert pipeline.current_version == "v0002"
    versions = sorted(entry.name for entry in (tmp_path / "versions").iterdir())
    assert versions == ["v0001", "v0002"], "old checkpoints stay for rollback"
    assert not list(tmp_path.glob(".current-*")), "temp symlink cleaned up"


def test_train_endpoint_requires_api_key_and_problem_envelope(client):
    response = client.post("/v1/train", json={"rows": make_rows(150)}, headers={})
    assert response.status_code in (401, 403)
    assert response.headers["content-type"].startswith("application/problem+json")
    assert response.json()["status"] == response.status_code

    wrong = client.post(
        "/v1/train", json={"rows": make_rows(150)}, headers={"X-API-Key": "wrong"}
    )
    assert wrong.status_code == 403
    assert wrong.headers["content-type"].startswith("application/problem+json")


def test_train_endpoint_validates_body_with_problem_envelope(client):
    response = client.post("/v1/train", json={"rows": []}, headers=HEADERS)
    assert response.status_code == 422
    assert response.headers["content-type"].startswith("application/problem+json")
    assert response.json()["code"] == "laya_request_invalid"


def test_train_endpoint_promotes_and_service_keeps_serving(client, tmp_path: Path, monkeypatch):
    monkeypatch.setattr(main, "training_pipeline", TrainingPipeline(tmp_path))
    payload = {"rows": make_rows(150)}
    response = client.post("/v1/train", json=payload, headers=HEADERS)
    assert response.status_code == 200
    body = response.json()
    assert body["promoted"] is True
    assert body["checkpoint_version"] == "v0001"
    assert body["smoke"]["passed"] is True
    assert body["report"]["n_fit"] == 140
    assert body["report"]["n_fit"] + body["smoke"]["checked"] == 150

    # The service keeps classifying after the atomic swap.
    decision = client.post(
        "/v1/classify",
        json={"schema_name": "finance_triage", "state": STATES["finance_triage"]},
        headers=HEADERS,
    )
    assert decision.status_code == 200
    assert decision.json()["route"] in ("auto", "review")

    # A second promotion supersedes v0001 atomically while keeping it on disk.
    second = client.post("/v1/train", json=payload, headers=HEADERS).json()
    assert second["promoted"] is True
    assert second["checkpoint_version"] == "v0002"
    assert main.training_pipeline.current_version == "v0002"


def test_concurrent_trains_are_serialized_and_versions_unique(tmp_path: Path):
    """Two threads calling /v1/train concurrently never share state or versions."""
    from concurrent.futures import ThreadPoolExecutor

    pipeline = TrainingPipeline(tmp_path)
    rows = make_rows(150)
    with ThreadPoolExecutor(max_workers=2) as pool:
        outcomes = list(pool.map(pipeline.train, [rows, rows]))
    assert all(outcome["promoted"] is True for outcome in outcomes)
    versions = sorted(outcome["checkpoint_version"] for outcome in outcomes)
    assert versions == ["v0001", "v0002"], "versions are allocated atomically"
    assert sorted(p.name for p in (tmp_path / "versions").iterdir()) == [
        "v0001",
        "v0002",
    ]
    assert pipeline.current_version == "v0002"
    current = pipeline.current_checkpoint()
    assert current is not None
    verify_manifest(current)
