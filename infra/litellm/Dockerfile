# TASK-404 — LiteLLM Proxy side service (same deployment shape as
# services/laya-service: non-root, HEALTHCHECK, internal Coolify resource).
FROM ghcr.io/berriai/litellm:main-stable

WORKDIR /app
COPY config.yaml /app/config.yaml

# The upstream image already runs as non-root (uid 65532) and ships no
# useradd/adduser binary, so no account creation or USER switch is needed.

EXPOSE 4000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:4000/health/liveliness', timeout=3)"

CMD ["litellm", "--config", "/app/config.yaml", "--port", "4000", "--host", "0.0.0.0"]
