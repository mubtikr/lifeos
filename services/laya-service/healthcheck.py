"""Container healthcheck: probes the Unix socket when configured, else TCP."""

import os
import socket
import urllib.request


class _UnixConnection(urllib.request.HTTPConnection):
    def __init__(self, path: str) -> None:
        super().__init__("localhost")
        self._path = path

    def connect(self) -> None:
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.connect(self._path)


uds = os.environ.get("LAYA_UDS_PATH")
if uds:
    connection = _UnixConnection(uds)
    connection.request("GET", "/health/live")
    assert connection.getresponse().status == 200
else:
    urllib.request.urlopen("http://127.0.0.1:8000/health/live", timeout=3)
