"""Exercise the actual HTTP readiness handler without a live Nakama server."""
import http.server
import importlib.util
import json
from pathlib import Path
import threading
import unittest
import urllib.error
import urllib.request

path = Path(__file__).resolve().parents[2] / "backend/deploy/supervise.py"
spec = importlib.util.spec_from_file_location("supervise", path)
supervise = importlib.util.module_from_spec(spec)
spec.loader.exec_module(supervise)


class Process:
    exit_code = None

    def poll(self):
        return self.exit_code


class ReadinessTests(unittest.TestCase):
    def test_requires_admission_and_live_process(self):
        process = Process()
        status = supervise.Status({"commit": "a" * 40, "combat_contract": "test"}, process)
        self.assertFalse(status.payload()[0])
        status.ready = True
        status.fingerprint = "b" * 64
        self.assertTrue(status.payload()[0])
        process.exit_code = 1
        self.assertFalse(status.payload()[0])

    def test_http_reports_exact_commit_and_refuses_false_green(self):
        status = supervise.Status({"commit": "c" * 40, "combat_contract": "test-contract"}, Process())
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), supervise.handler_for(status))
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        url = f"http://127.0.0.1:{server.server_port}/health"
        try:
            with self.assertRaises(urllib.error.HTTPError) as failure:
                urllib.request.urlopen(url, timeout=2)
            self.assertEqual(failure.exception.code, 503)
            failure.exception.close()
            status.ready = True
            status.fingerprint = "d" * 64
            with urllib.request.urlopen(url, timeout=2) as response:
                body = json.load(response)
                self.assertEqual(body["version"], "c" * 40)
                self.assertEqual(body["rules_fingerprint"], "d" * 64)
                self.assertEqual(body["combat_contract"], "test-contract")
                self.assertEqual(response.headers["Cache-Control"], "no-store")
        finally:
            server.shutdown()
            server.server_close()
            thread.join(timeout=2)


if __name__ == "__main__":
    unittest.main()
