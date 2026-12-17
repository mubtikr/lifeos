"""Weekly local Laya CPU fine-tuning + conformal calibration (TASK-405).

AC1: *Given* >=150 confirmed feedback samples, *when* the weekly calibration
job runs, *then* laya-service updates the checkpoint safely, marks samples
used_in_training = true (the Rust worker does the marking after promotion),
and passes smoke classification before promoting.

The pipeline is local-only: ``agent.fit`` / ``agent.calibrate`` run on CPU
(~34 s, $0 GPU), write a versioned checkpoint directory, verify its SHA-256
manifest, smoke-classify a held-out slice, and atomically flip the serving
``current`` pointer. Any failure leaves the previously served checkpoint
untouched (rollback safety) and reports ``promoted = false``.
"""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import threading
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

# Doc 04 §2.1(5): calibration unlocks once 150 confirmed samples exist.
DEFAULT_MIN_TRAIN_ROWS = 150
# Held-out rows re-classified by the smoke gate before promotion.
SMOKE_ROWS = 10
# Smoke gate: at least half the checked rows must agree with the confirmed label.
SMOKE_MIN_AGREEMENT = 0.5
# Manifest format for local checkpoints (mirrors laya-policy/1 shape).
MANIFEST_FORMAT = "laya-policy/1"

# The primary (first) question per schema, used by the smoke gate to compare
# the candidate argmax against each row's confirmed_label.
PRIMARY_QUESTION = {
    "finance_triage": "bucket",
    "screen_telemetry": "focus_class",
    "notification_urgency": "severity_tier",
    "listing_sanitizer": "is_installment_or_junk",
    "utterance_gatekeeper": "segment_type",
}


class TrainingError(Exception):
    """Raised when a checkpoint cannot be produced or verified."""


@dataclass
class TrainingOutcome:
    promoted: bool
    checkpoint_version: str | None = None
    reason: str | None = None
    report: dict[str, Any] = field(default_factory=dict)
    smoke: dict[str, Any] = field(default_factory=dict)

    def as_dict(self) -> dict[str, Any]:
        return {
            "promoted": self.promoted,
            "checkpoint_version": self.checkpoint_version,
            "reason": self.reason,
            "report": self.report,
            "smoke": self.smoke,
        }


def _sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def verify_manifest(directory: Path) -> None:
    """Checks every file listed in ``manifest.json`` against its SHA-256.

    Raises :class:`TrainingError` on any mismatch (verify-before-install, the
    same contract as ``laya.load_calibration(..., verify=True)``).
    """
    manifest_path = directory / "manifest.json"
    if not manifest_path.is_file():
        raise TrainingError("checkpoint manifest.json is missing")
    manifest = json.loads(manifest_path.read_text())
    if manifest.get("format") != MANIFEST_FORMAT:
        raise TrainingError(f"unexpected manifest format: {manifest.get('format')!r}")
    files = manifest.get("files") or {}
    if not files:
        raise TrainingError("checkpoint manifest lists no files")
    for name, expected in files.items():
        target = directory / name
        if not target.is_file():
            raise TrainingError(f"checkpoint file missing: {name}")
        actual = _sha256_file(target)
        if actual != expected:
            raise TrainingError(f"checkpoint hash mismatch for {name}")


def _write_manifest(directory: Path, engine: str, model: str) -> None:
    files = {
        path.name: _sha256_file(path)
        for path in sorted(directory.iterdir())
        if path.is_file() and path.name != "manifest.json"
    }
    manifest = {
        "format": MANIFEST_FORMAT,
        "engine": engine,
        "model": model,
        "engine_sha256": hashlib.sha256(engine.encode()).hexdigest(),
        "files": files,
    }
    (directory / "manifest.json").write_text(json.dumps(manifest, sort_keys=True))


def _group_rows(rows: list[dict[str, Any]]) -> dict[str, list[dict[str, Any]]]:
    grouped: dict[str, list[dict[str, Any]]] = {}
    for row in rows:
        schema = row.get("schema_name")
        if schema not in PRIMARY_QUESTION:
            raise TrainingError(f"unknown schema_name: {schema!r}")
        if row.get("confirmed_label") is None:
            raise TrainingError("confirmed_label is required for training rows")
        grouped.setdefault(schema, []).append(row)
    return grouped


def _split_smoke(
    grouped: dict[str, list[dict[str, Any]]], limit: int = SMOKE_ROWS
) -> tuple[dict[str, list[dict[str, Any]]], list[dict[str, Any]]]:
    """Splits rows into a training set and a deterministic held-out smoke set.

    The held-out rows are selected by index (the final row of every schema
    group with >=2 rows, then earlier rows up to ``limit``) and are NEVER
    passed to ``fit_and_calibrate`` — the smoke gate classifies rows the
    candidate checkpoint has not trained on.
    """
    held_out: dict[str, set[int]] = {}
    count = 0
    for schema in sorted(grouped):
        rows = grouped[schema]
        indices: set[int] = set()
        if len(rows) >= 2:
            indices.add(len(rows) - 1)
            count += 1
        held_out[schema] = indices
    for schema in sorted(grouped):
        rows = grouped[schema]
        for index in range(len(rows) - 1):
            if count >= limit:
                break
            if index not in held_out[schema]:
                held_out[schema].add(index)
                count += 1
        if count >= limit:
            break
    train: dict[str, list[dict[str, Any]]] = {}
    smoke: list[dict[str, Any]] = []
    for schema in sorted(grouped):
        rows = grouped[schema]
        keep: list[dict[str, Any]] = []
        for index, row in enumerate(rows):
            if index in held_out[schema]:
                smoke.append(row)
            else:
                keep.append(row)
        if keep:
            train[schema] = keep
    return train, smoke


class MockTrainingBackend:
    """Deterministic local stand-in used by tests and offline dev."""

    engine = "mock-linear"
    model = "lifeos-laya-mock"

    def __init__(self, *, poison_smoke: bool = False) -> None:
        self._poison_smoke = poison_smoke
        self._heads: dict[str, dict[str, int]] = {}

    def fit_and_calibrate(self, grouped: dict[str, list[dict[str, Any]]], staging: Path) -> dict[str, Any]:
        self._heads = {}
        n_fit = 0
        for schema, rows in grouped.items():
            counts: dict[str, int] = {}
            for row in rows:
                label = str(row["confirmed_label"])
                counts[label] = counts.get(label, 0) + 1
                n_fit += 1
            self._heads[schema] = counts
        # Write the checkpoint artifacts into the staging directory.
        (staging / "heads.json").write_text(json.dumps(self._heads, sort_keys=True))
        (staging / "calibration.json").write_text(json.dumps({
            "alpha": 0.1,
            "temperature": 1.0,
            "conformal_qhat": {schema: 0.0 for schema in grouped},
            "band": {schema: 0.0 for schema in grouped},
        }, sort_keys=True))
        _write_manifest(staging, self.engine, self.model)
        return {
            "n_fit": n_fit,
            "n_calibrate": n_fit,
            "kept": len(self._heads),
            "serving": sorted(self._heads),
        }

    def smoke_classify(self, rows: list[dict[str, Any]]) -> list[tuple[str, str, str]]:
        """Returns (schema, predicted, confirmed) for each smoke row."""
        results = []
        for row in rows:
            schema = row["schema_name"]
            heads = self._heads.get(schema, {})
            predicted = max(heads, key=heads.get) if heads else ""
            if self._poison_smoke:
                predicted = "__poisoned__"
            results.append((schema, predicted, str(row["confirmed_label"])))
        return results


class LayaTrainingBackend:
    """Real laya[serve] engine: ``agent.fit`` / ``agent.calibrate`` on CPU.

    Uses the SDK checkpoint artifacts (``heads.npz`` + ``calibration.json`` +
    ``manifest.json``) and ``load_calibration(..., verify=True)`` as the
    verify-before-install gate.
    """

    engine = "laya-vega"
    model = os.environ.get("LAYA_MODEL_ID", "convaiinnovations/laya-multilingual")

    def __init__(self) -> None:
        import laya

        self._laya = laya
        self._model_id = self.model
        self._agent = self._new_agent()
        self._staging_dir: Path | None = None

    def _new_agent(self):
        return self._laya.Agent(self._model_id)

    def fit_and_calibrate(self, grouped: dict[str, list[dict[str, Any]]], staging: Path) -> dict[str, Any]:
        self._staging_dir = staging
        rows = [{"state": row["state_json"], "label": row["confirmed_label"]}
                for schema_rows in grouped.values() for row in schema_rows]
        report = self._agent.fit(rows, calibrate=True)
        self._agent.calibrate(rows)
        self._agent.save_calibration(str(staging))
        _write_manifest(staging, self.engine, self.model)
        return report if isinstance(report, dict) else {"report": report}

    def smoke_classify(self, rows: list[dict[str, Any]]) -> list[tuple[str, str, str]]:
        # A fresh agent loads the candidate checkpoint with verify=True before
        # any smoke decision is evaluated (verify-before-install contract).
        if self._staging_dir is None:
            raise TrainingError("no staging checkpoint to smoke-test")
        candidate = self._new_agent()
        candidate.load_calibration(str(self._staging_dir), verify=True)
        results = []
        for row in rows:
            schema = row["schema_name"]
            primary = PRIMARY_QUESTION[schema]
            prompt = {primary: {"type": "choice", "instructions": primary}}
            state = row["state_json"]
            answer = candidate.predict(state, prompt)["answers"].get(primary, {})
            probs = answer.get("probabilities") or {}
            if not probs and "noul" in answer:
                yes = float(answer.get("noul", 0.0))
                probs = {"true": yes, "false": max(0.0, 1.0 - yes)}
            predicted = max(probs, key=probs.get) if probs else ""
            results.append((schema, predicted, str(row["confirmed_label"])))
        return results


class TrainingPipeline:
    """Coordinates fit → verify → smoke → atomic checkpoint promotion."""

    def __init__(
        self,
        checkpoint_root: Path | str | None = None,
        *,
        min_rows: int | None = None,
        backend: str | None = None,
        training_backend: MockTrainingBackend | LayaTrainingBackend | None = None,
    ) -> None:
        root = checkpoint_root or os.environ.get("LAYA_CHECKPOINT_DIR") or "./laya-checkpoints"
        self._root = Path(root)
        self._min_rows = min_rows or int(
            os.environ.get("LAYA_MIN_TRAIN_ROWS", str(DEFAULT_MIN_TRAIN_ROWS))
        )
        mode = (backend or os.environ.get("LAYA_MODEL_BACKEND", "mock")).lower()
        if training_backend is not None:
            self._backend = training_backend
        elif mode == "laya":
            self._backend = LayaTrainingBackend()
        else:
            self._backend = MockTrainingBackend()
        self._current_version = self._discover_current()
        # FastAPI runs the sync /v1/train handler in a threadpool: serialize
        # the whole fit -> verify -> smoke -> promote pass so concurrent
        # requests never share backend state or collide on version numbers.
        self._lock = threading.Lock()

    @property
    def current_version(self) -> str | None:
        return self._current_version

    def current_checkpoint(self) -> Path | None:
        link = self._root / "current"
        if link.exists() or link.is_symlink():
            try:
                resolved = link.resolve(strict=True)
            except OSError:
                return None
            return resolved if resolved.is_dir() else None
        return None

    def _discover_current(self) -> str | None:
        link = self._root / "current"
        if link.is_symlink() or link.exists():
            try:
                return link.resolve(strict=True).name
            except OSError:
                return None
        return None

    def _next_version(self) -> str:
        versions = self._root / "versions"
        if not versions.is_dir():
            return "v0001"
        highest = 0
        for entry in versions.iterdir():
            name = entry.name
            if name.startswith("v") and name[1:].isdigit():
                highest = max(highest, int(name[1:]))
        return f"v{highest + 1:04d}"

    def _promote(self, staging: Path, version: str) -> None:
        versions = self._root / "versions"
        versions.mkdir(parents=True, exist_ok=True)
        target = versions / version
        if target.exists():
            raise TrainingError(f"checkpoint version already exists: {version}")
        # Atomic rename into the immutable versions directory...
        os.replace(staging, target)
        # ...then atomic pointer flip for `current`.
        link = self._root / "current"
        temp_link = self._root / f".current-{os.getpid()}-{int(time.time() * 1000)}"
        if temp_link.exists() or temp_link.is_symlink():
            temp_link.unlink()
        os.symlink(os.path.join("versions", version), temp_link)
        os.replace(temp_link, link)
        self._current_version = version

    def train(self, rows: list[dict[str, Any]]) -> dict[str, Any]:
        """Serializes one fit → verify → smoke → promote pass; never raises."""
        with self._lock:
            return self._train_locked(rows)

    def _train_locked(self, rows: list[dict[str, Any]]) -> dict[str, Any]:
        staging: Path | None = None
        try:
            grouped = _group_rows(rows)
            confirmed = sum(len(schema_rows) for schema_rows in grouped.values())
            if confirmed < self._min_rows:
                return TrainingOutcome(
                    promoted=False,
                    checkpoint_version=self._current_version,
                    reason=f"insufficient_rows:{confirmed}<{self._min_rows}",
                    smoke={"passed": False, "checked": 0},
                ).as_dict()

            train_grouped, smoke_rows = _split_smoke(grouped)
            if not smoke_rows:
                return TrainingOutcome(
                    promoted=False,
                    checkpoint_version=self._current_version,
                    reason="smoke_unavailable",
                    smoke={"passed": False, "checked": 0},
                ).as_dict()

            self._root.mkdir(parents=True, exist_ok=True)
            staging = self._root / f"staging-{int(time.time() * 1000)}-{os.getpid()}"
            staging.mkdir(parents=True, exist_ok=False)
            try:
                report = self._backend.fit_and_calibrate(train_grouped, staging)
                verify_manifest(staging)
            except Exception as error:  # noqa: BLE001 — any fit/verify failure rolls back
                shutil.rmtree(staging, ignore_errors=True)
                return TrainingOutcome(
                    promoted=False,
                    checkpoint_version=self._current_version,
                    reason=f"training_failed:{error}",
                    smoke={"passed": False, "checked": 0},
                ).as_dict()

            smoke = self._run_smoke(smoke_rows)
            if not smoke["passed"]:
                shutil.rmtree(staging, ignore_errors=True)
                return TrainingOutcome(
                    promoted=False,
                    checkpoint_version=self._current_version,
                    reason="smoke_failed",
                    report=report,
                    smoke=smoke,
                ).as_dict()

            version = self._next_version()
            try:
                self._promote(staging, version)
            except Exception as error:  # noqa: BLE001 — promotion failure rolls back
                shutil.rmtree(staging, ignore_errors=True)
                return TrainingOutcome(
                    promoted=False,
                    checkpoint_version=self._current_version,
                    reason=f"promotion_failed:{error}",
                    report=report,
                    smoke=smoke,
                ).as_dict()

            return TrainingOutcome(
                promoted=True,
                checkpoint_version=version,
                reason=None,
                report=report,
                smoke=smoke,
            ).as_dict()
        except Exception as error:  # noqa: BLE001 — never 500 on a training batch
            if staging is not None:
                shutil.rmtree(staging, ignore_errors=True)
            return TrainingOutcome(
                promoted=False,
                checkpoint_version=self._current_version,
                reason=f"invalid_request:{error}",
                smoke={"passed": False, "checked": 0},
            ).as_dict()

    def _run_smoke(self, smoke_rows: list[dict[str, Any]]) -> dict[str, Any]:
        if not smoke_rows:
            return {"passed": False, "checked": 0}
        try:
            results = self._backend.smoke_classify(smoke_rows)
        except Exception:  # noqa: BLE001 — smoke failure just blocks promotion
            return {"passed": False, "checked": 0}
        checked = len(results)
        if checked == 0 or any(not predicted for _schema, predicted, _confirmed in results):
            return {"passed": False, "checked": checked}
        agreements = sum(
            1
            for _schema, predicted, confirmed in results
            if predicted == confirmed
        )
        accuracy = agreements / checked
        passed = accuracy + 1e-9 >= SMOKE_MIN_AGREEMENT
        return {"passed": passed, "checked": checked, "agreement": round(accuracy, 4)}


def build_training_pipeline() -> TrainingPipeline:
    """Builds the process-wide pipeline from the environment."""
    return TrainingPipeline()
