FROM python:3.12-slim

WORKDIR /app
COPY main.py .

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health/live')"

CMD ["python", "main.py"]
