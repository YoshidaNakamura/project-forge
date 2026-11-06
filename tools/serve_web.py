"""Serve the web export locally, the way itch serves it, to play a build before it goes up.

The Godot web build needs cross-origin isolation (SharedArrayBuffer), so the
page must come with COOP/COEP headers; a plain `python -m http.server` lacks
them and the game will not start. Used on 06/11 to play build 63 and 64 when
the itch Draft page 404'd for a browser not signed in to itch.

    python tools/serve_web.py build/web        # then open http://127.0.0.1:8763

Listens on 127.0.0.1 only. Ctrl+C stops it.
"""
import functools
import http.server
import sys

PORT = 8763


class IsolatedHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    root = sys.argv[1] if len(sys.argv) > 1 else "build/web"
    print(f"Serving {root} on http://127.0.0.1:{PORT}")
    http.server.ThreadingHTTPServer(
        ("127.0.0.1", PORT), functools.partial(IsolatedHandler, directory=root)
    ).serve_forever()
