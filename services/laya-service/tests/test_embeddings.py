"""Contract tests for the local 1024-dim embedding endpoint (TASK-406)."""

import math

import pytest
from conftest import HEADERS

from embeddings import EMBEDDING_DIM, FastembedBackend, MockEmbedBackend
from main import embedder


def test_embed_requires_api_key(client):
    response = client.post("/v1/embed", json={"inputs": ["hello"]}, headers={})
    assert response.status_code in (401, 403)
    assert response.headers["content-type"].startswith("application/problem+json")
    assert response.json()["status"] == response.status_code

    wrong = client.post("/v1/embed", json={"inputs": ["hello"]}, headers={"X-API-Key": "nope"})
    assert wrong.status_code in (401, 403)


def test_embed_mock_backend_is_deterministic_1024d(client):
    first = client.post("/v1/embed", json={"inputs": ["zakat savings"]}, headers=HEADERS)
    second = client.post("/v1/embed", json={"inputs": ["zakat savings"]}, headers=HEADERS)
    assert first.status_code == 200
    body = first.json()
    assert body["dim"] == EMBEDDING_DIM == 1024
    assert body["model"] == embedder.model_name
    assert body["embeddings"] == second.json()["embeddings"]
    vector = body["embeddings"][0]
    assert len(vector) == EMBEDDING_DIM
    assert all(math.isfinite(value) for value in vector)
    assert -1.0 <= min(vector) and max(vector) <= 1.0


def test_embed_accepts_arabic_and_english_batch(client):
    inputs = ["zakat savings target", "الزكاة على المال المدخر", "Fajr deep work"]
    response = client.post("/v1/embed", json={"inputs": inputs}, headers=HEADERS)
    assert response.status_code == 200
    vectors = response.json()["embeddings"]
    assert len(vectors) == len(inputs)
    assert all(len(vector) == EMBEDDING_DIM for vector in vectors)
    # order preserved: single calls match their batch slots
    single = client.post("/v1/embed", json={"inputs": [inputs[1]]}, headers=HEADERS).json()
    assert single["embeddings"][0] == vectors[1]
    # Arabic and English inputs do not collapse to the same vector
    assert vectors[0] != vectors[1]


def test_embed_validates_inputs(client):
    empty = client.post("/v1/embed", json={"inputs": []}, headers=HEADERS)
    assert empty.status_code == 422
    assert empty.headers["content-type"].startswith("application/problem+json")
    blank = client.post("/v1/embed", json={"inputs": ["   "]}, headers=HEADERS)
    assert blank.status_code == 422


def test_embed_live_backend_absent_returns_problem(client, monkeypatch):
    import main

    class UnavailableBackend(FastembedBackend):
        def _load(self):  # type: ignore[no-untyped-def]
            raise RuntimeError("fastembed model files unavailable")

    monkeypatch.setattr(main, "embedder", UnavailableBackend("BAAI/bge-m3"))
    response = client.post("/v1/embed", json={"inputs": ["hello"]}, headers=HEADERS)
    assert response.status_code == 503
    assert response.headers["content-type"].startswith("application/problem+json")
    body = response.json()
    assert body["status"] == 503
    assert "embedding backend unavailable" in body["detail"]


def test_mock_backend_unit_is_deterministic():
    backend = MockEmbedBackend()
    a = backend.embed(["x", "y"])
    b = backend.embed(["x", "y"])
    assert a == b
    assert a[0] != a[1]
    assert all(len(v) == EMBEDDING_DIM for v in a)
