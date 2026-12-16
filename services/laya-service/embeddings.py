"""Local ONNX embedding backend for the TASK-406 memory engine (Doc 04 §5.7).

1024-dim vectors from Qwen3-Embedding-0.6B / BGE-M3 (both Apache-2.0 /
MIT-compatible local models) via `fastembed` (ONNX Runtime): $0 API cost,
Egyptian Arabic + English, zero cloud leakage — text never leaves the host.

`MockEmbedBackend` (default) is a deterministic hash-derived embedder so the
contract tests run without downloading model weights; production sets
`LAYA_EMBED_BACKEND=fastembed` and `EMBEDDING_MODEL` (default `BAAI/bge-m3`).
"""

from __future__ import annotations

import hashlib
import os
import struct
from typing import Protocol

EMBEDDING_DIM = 1024
DEFAULT_MODEL = "BAAI/bge-m3"


class EmbeddingBackend(Protocol):
    """Anything that turns text into fixed-width local vectors."""

    model_name: str

    def embed(self, texts: list[str]) -> list[list[float]]:
        """Returns one vector per input, preserving order."""


class MockEmbedBackend:
    """Deterministic 1024-dim vectors derived from SHA-256 of the input."""

    model_name = "mock-1024"

    def embed(self, texts: list[str]) -> list[list[float]]:
        return [self._vector(text) for text in texts]

    @staticmethod
    def _vector(text: str) -> list[float]:
        values: list[float] = []
        counter = 0
        while len(values) < EMBEDDING_DIM:
            digest = hashlib.sha256(f"{text}\x00{counter}".encode()).digest()
            for offset in range(0, len(digest), 4):
                if len(values) == EMBEDDING_DIM:
                    break
                raw = struct.unpack(">I", digest[offset:offset + 4])[0]
                values.append((raw / 0xFFFFFFFF) * 2.0 - 1.0)
            counter += 1
        return values


class FastembedBackend:
    """Local ONNX backend over `fastembed.TextEmbedding` (lazy model load)."""

    def __init__(self, model_name: str | None = None) -> None:
        self.model_name = model_name or os.environ.get("EMBEDDING_MODEL", DEFAULT_MODEL)
        self._model = None

    def _load(self):  # type: ignore[no-untyped-def]
        if self._model is None:
            from fastembed import TextEmbedding  # local ONNX; lazy import

            self._model = TextEmbedding(model_name=self.model_name)
        return self._model

    def embed(self, texts: list[str]) -> list[list[float]]:
        model = self._load()
        vectors = [[float(value) for value in vector] for vector in model.embed(texts)]
        for vector in vectors:
            if len(vector) != EMBEDDING_DIM:
                raise RuntimeError(
                    f"model {self.model_name} produced dim {len(vector)}, expected {EMBEDDING_DIM}"
                )
        return vectors


def build_embedder() -> EmbeddingBackend:
    """mock (default) or the local ONNX backend (LAYA_EMBED_BACKEND=fastembed)."""
    live = os.environ.get("LAYA_EMBED_BACKEND", "mock").lower() == "fastembed"
    return FastembedBackend() if live else MockEmbedBackend()
