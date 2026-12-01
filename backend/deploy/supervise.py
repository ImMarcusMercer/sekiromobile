"""Readiness endpoint for the existing Godot admission-ready marker, not a second game authority."""
import http.server
import json
from pathlib import Path
import signal
import subprocess
import threading


class Status:
    def __init__(self, metadata, process):
        self.metadata = metadata
        self.process = process
        self.ready = False
        self.fingerprint = ""

    def payload(self):
        healthy = self.ready and self.process.poll() is None
        return healthy, {"status": "ok" if healthy else "starting_or_stopped",
                         "version": self.metadata["commit"],
                         "combat_contract": self.metadata["combat_contract"],
                         "rules_fingerprint": self.fingerprint}


def handler_for(status):
    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path != "/health":
                self.send_error(404)
                return
            healthy, payload = status.payload()
            data = json.dumps(payload).encode()
            self.send_response(200 if healthy else 503)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def log_message(self, *_args):
            pass
    return Handler


def main():
    metadata = json.loads(Path("/app/build-info.json").read_text())
    process = subprocess.Popen(["/app/MortalBlade.x86_64", "--headless", "--", "--server",
                                "--online-server", "--bind", "0.0.0.0", "--port", "7777"],
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
    status = Status(metadata, process)
    server = http.server.ThreadingHTTPServer(("0.0.0.0", 8080), handler_for(status))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    def stop(_signum, _frame):
        status.ready = False
        process.terminate()
        try:
            process.wait(timeout=15)
        except subprocess.TimeoutExpired:
            process.kill()
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    try:
        for line in process.stdout:
            print(line, end="", flush=True)
            if line.startswith("ONLINE_ADMISSION_READY rules="):
                status.fingerprint = line.split("=", 1)[1].strip()
                status.ready = True
        raise SystemExit(process.wait())
    finally:
        status.ready = False
        server.shutdown()
        if process.poll() is None:
            stop(None, None)


if __name__ == "__main__":
    main()
