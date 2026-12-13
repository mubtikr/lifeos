FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    LAYA_MODEL_BACKEND=mock

WORKDIR /app

RUN groupadd --system laya && useradd --system --gid laya laya

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py .

USER laya

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health/live')"

# TCP on :8000 by default; set LAYA_UDS_PATH for the Unix-socket transport.
CMD ["sh", "-c", "if [ -n \"$LAYA_UDS_PATH\" ]; then exec uvicorn main:app --uds \"$LAYA_UDS_PATH\"; else exec uvicorn main:app --host 0.0.0.0 --port 8000; fi"]
