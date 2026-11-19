"""Serve the web export locally with itch-like gzip responses.

The Godot web build needs cross-origin isolation (SharedArrayBuffer), and itch
gzips big export files. This server keeps both behaviors local so gzip-only bugs
can be found before upload. A plain server is available for old-style checks.

    python tools/serve_web.py build/web --port 8763
    python tools/serve_web.py build/web --plain

Listens on 127.0.0.1 only. Ctrl+C stops it.
"""
import argparse
import functools
import gzip
import http.server
import mimetypes
import os
from urllib.parse import unquote, urlsplit

PORT = 8763
GZIP_SUFFIXES = (".pck", ".wasm", ".js", ".html")
GZIP_CACHE: dict[tuple[str, int], bytes] = {}


class IsolatedHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, plain: bool = False, **kwargs):
        self.plain = plain
        super().__init__(*args, **kwargs)

    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()

    def do_GET(self):
        if not self.plain:
            path = unquote(urlsplit(self.path).path).lower()
            if path.endswith(GZIP_SUFFIXES):
                accept_encoding = self.headers.get("Accept-Encoding", "")
                encodings = [
                    encoding.strip().lower().split(";", 1)[0]
                    for encoding in accept_encoding.split(",")
                ]
                if "gzip" in encodings:
                    file_path = self.translate_path(urlsplit(self.path).path)
                    if os.path.isfile(file_path):
                        stat = os.stat(file_path)
                        key = (file_path, stat.st_mtime_ns)
                        body = GZIP_CACHE.get(key)
                        if body is None:
                            with open(file_path, "rb") as source:
                                body = gzip.compress(source.read(), mtime=0)
                            GZIP_CACHE[key] = body
                        content_type = mimetypes.guess_type(file_path)[0]
                        if content_type is None:
                            content_type = "application/octet-stream"
                        self.send_response(http.HTTPStatus.OK)
                        self.send_header("Content-Type", content_type)
                        self.send_header("Content-Encoding", "gzip")
                        self.send_header("Content-Length", str(len(body)))
                        self.end_headers()
                        self.wfile.write(body)
                        return

        super().do_GET()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Serve a Godot web export locally.")
    parser.add_argument("root", nargs="?", default="build/web")
    parser.add_argument("--port", type=int, default=PORT)
    parser.add_argument("--plain", action="store_true")
    args = parser.parse_args()
    print(f"Serving {args.root} on http://127.0.0.1:{args.port}")
    http.server.ThreadingHTTPServer(
        ("127.0.0.1", args.port),
        functools.partial(IsolatedHandler, directory=args.root, plain=args.plain),
    ).serve_forever()
