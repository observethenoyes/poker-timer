"""Poker timer: serves the page and one shared state to every screen on the home network."""
import json, os, socket, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
FILE = os.path.join(HERE, "state.json")
PORT = 8080
lock = threading.Lock()
try:
    with open(FILE) as f:
        state = json.load(f)
except (OSError, ValueError):
    state = None


def address():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("192.0.2.1", 9))  # sends nothing, only picks the network card
        ip = s.getsockname()[0]
    except OSError:
        ip = socket.gethostname() + ".local"
    finally:
        s.close()
    return f"http://{ip}:{PORT}"


class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = 30

    def out(self, code, body=b"", kind="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/":
            with open(os.path.join(HERE, "index.html"), "rb") as f:
                self.out(200, f.read(), "text/html; charset=utf-8")
        elif path == "/state":
            with lock:
                now = state
            self.out(200, json.dumps({"state": now, "now": time.time() * 1000, "url": address()}).encode())
        else:
            self.out(404)

    def do_POST(self):
        global state
        self.close_connection = True
        n = int(self.headers.get("Content-Length") or 0)
        if self.path != "/state" or not 0 < n < 20000 or self.headers.get("Content-Type") != "application/json":
            return self.out(400)
        try:
            new = json.loads(self.rfile.read(n))
            assert isinstance(new, dict)
        except (ValueError, AssertionError):
            return self.out(400)
        with lock:
            state = new
            with open(FILE + ".tmp", "w") as f:
                json.dump(new, f)
            os.replace(FILE + ".tmp", FILE)
        self.out(200, b"{}")

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", PORT), H).serve_forever()
