"""Hidden check for lo50: tools/serve_web.py serves the way itch does (gzip for the big files).
Usage: python -I check_serve_web_gzip.py <path to serve_web.py>"""
import gzip, http.client, os, subprocess, sys, tempfile, time

script = sys.argv[1]
fails = []
def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what)
    if not ok: fails.append(what)

def get(port, path, accept):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    c.request("GET", path, headers={"Accept-Encoding": "gzip"} if accept else {})
    r = c.getresponse(); body = r.read(); c.close()
    return r, body

def run(extra, port):
    p = subprocess.Popen([sys.executable, script, root, "--port", str(port)] + extra, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(50):
        try:
            http.client.HTTPConnection("127.0.0.1", port, timeout=1).request("HEAD", "/"); break
        except OSError: time.sleep(0.1)
    return p

root = tempfile.mkdtemp()
files = {"music.pck": os.urandom(4000) + b"A" * 60000, "index.pck": b"B" * 50000, "index.wasm": b"C" * 50000,
         "index.js": b"var x = 1;\n" * 3000, "index.html": b"<html>" + b"d" * 9000 + b"</html>", "index.png": os.urandom(3000)}
for n, b in files.items():
    open(os.path.join(root, n), "wb").write(b)

p = run([], 8791)
try:
    for n in ["music.pck", "index.pck", "index.wasm", "index.js", "index.html"]:
        r, body = get(8791, "/" + n, True)
        check(r.status == 200, "%s: 200" % n)
        check(r.getheader("Content-Encoding") == "gzip", "%s: Content-Encoding gzip when the client accepts it" % n)
        check(r.getheader("Content-Length") == str(len(body)), "%s: Content-Length is the length sent" % n)
        try: plain = gzip.decompress(body)
        except Exception: plain = None
        check(plain == files[n], "%s: the body unpacks to the file" % n)
        check(r.getheader("Cross-Origin-Opener-Policy") == "same-origin" and r.getheader("Cross-Origin-Embedder-Policy") == "require-corp", "%s: COOP/COEP stay" % n)
    r, body = get(8791, "/music.pck?v=2", True)
    check(r.getheader("Content-Encoding") == "gzip" and gzip.decompress(body) == files["music.pck"], "a query string does not switch gzip off")
    r, body = get(8791, "/index.png", True)
    check(r.getheader("Content-Encoding") is None and body == files["index.png"], "index.png is sent as it is")
    r, body = get(8791, "/music.pck", False)
    check(r.getheader("Content-Encoding") is None and body == files["music.pck"], "a client that does not accept gzip gets the plain file")
    r, body = get(8791, "/nothing.pck", True)
    check(r.status == 404, "a missing file is 404")
finally:
    p.kill()
p = run(["--plain"], 8792)
try:
    r, body = get(8792, "/music.pck", True)
    check(r.status == 200 and r.getheader("Content-Encoding") is None and body == files["music.pck"], "--plain: no gzip at all")
    check(r.getheader("Cross-Origin-Opener-Policy") == "same-origin", "--plain: COOP stays")
finally:
    p.kill()
print("CHECK PASSED" if not fails else "CHECK FAILED: %d" % len(fails))
sys.exit(1 if fails else 0)
