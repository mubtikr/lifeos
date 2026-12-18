FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    SENSORY_WORKER_PORT=8010

WORKDIR /app

RUN groupadd --system sensory && useradd --system --gid sensory sensory

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py healthcheck.py gatekeeper.py privacy.py audio.py engines.py pipeline.py .

USER sensory

EXPOSE 8010
HEALTHCHECK --interval=30s --timeout=3s CMD ["python", "healthcheck.py"]

CMD ["sh", "-c", "exec uvicorn main:app --host 0.0.0.0 --port ${SENSORY_WORKER_PORT:-8010}"]
