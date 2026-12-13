"""laya-service stub (TASK-001).

Serves the liveness route only so Coolify and compose healthchecks pass.
The real laya[serve] inference service ships with TASK-405.
"""

from http.server import BaseHTTPRequestHandler, HTTPServer


class HealthHandler(BaseHTTPRequestHandler):
    """Answers GET /health/live with 200; everything else 404."""

    def do_GET(self) -> None:  # noqa: N802 - http.server API
        if self.path == "/health/live":
            body = b'{"status":"ok"}'
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_response(404)
            self.end_headers()


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8000), HealthHandler).serve_forever()
