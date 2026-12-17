"""Container health probe for the internal LiteLLM proxy (Coolify + Docker HEALTHCHECK)."""

import urllib.request

urllib.request.urlopen("http://127.0.0.1:4000/health/liveliness", timeout=3)
