FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    LAYA_MODEL_BACKEND=mock \
    LAYA_EMBED_BACKEND=fastembed

WORKDIR /app

RUN groupadd --system laya && useradd --system --gid laya laya

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py healthcheck.py embeddings.py training.py .

USER laya

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s CMD ["python", "healthcheck.py"]

# TCP on :8000 by default; set LAYA_UDS_PATH for the Unix-socket transport.
CMD ["sh", "-c", "if [ -n \"$LAYA_UDS_PATH\" ]; then exec uvicorn main:app --uds \"$LAYA_UDS_PATH\"; else exec uvicorn main:app --host 0.0.0.0 --port 8000; fi"]
