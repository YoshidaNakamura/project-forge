"""Serve build/web gzipped (as itch does) with a total bandwidth cap, for timing the first frame.

Usage: python -I tools/serve_web_throttled.py <web_dir> <port> <mbps>   (mbps 0 = no cap)
Every response body is gzip level 6 (Content-Encoding: gzip); all connections share one cap.
COOP/COEP headers as tools/serve_web.py. 127.0.0.1 only.
"""
import gzip
import http.server
import mimetypes
import os
import sys
import threading
import time

ROOT, PORT, MBPS = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
RATE = MBPS * 1_000_000 / 8  # bytes per second, 0 = unlimited
CHUNK = 16 * 1024
_lock = threading.Lock()
_next = [time.monotonic()]
_cache = {}
mimetypes.add_type("application/wasm", ".wasm")


def _wait_for(n: int) -> None:
    if RATE <= 0:
        return
    with _lock:
        now = time.monotonic()
        start = max(now, _next[0])
        _next[0] = start + n / RATE
    delay = start + n / RATE - time.monotonic()
    if delay > 0:
        time.sleep(delay)


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split("?", 1)[0].lstrip("/") or "index.html"
        full = os.path.normpath(os.path.join(ROOT, path))
        if not full.startswith(os.path.normpath(ROOT)) or not os.path.isfile(full):
            self.send_error(404)
            return
        if full not in _cache:
            with open(full, "rb") as f:
                _cache[full] = gzip.compress(f.read(), 6)
        body = _cache[full]
        self.send_response(200)
        self.send_header("Content-Type", mimetypes.guess_type(full)[0] or "application/octet-stream")
        self.send_header("Content-Encoding", "gzip")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.end_headers()
        for i in range(0, len(body), CHUNK):
            part = body[i:i + CHUNK]
            _wait_for(len(part))
            try:
                self.wfile.write(part)
            except (BrokenPipeError, ConnectionResetError):
                return

    def log_message(self, *args):
        pass


print(f"serving {ROOT} gzip on http://127.0.0.1:{PORT} cap {MBPS} Mbps", flush=True)
http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
