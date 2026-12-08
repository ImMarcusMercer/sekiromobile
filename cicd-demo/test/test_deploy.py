"""Deployment transaction tests use a fake Docker driver; no container result is claimed."""
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import importlib.util
import json
import os
from pathlib import Path
import shutil
import tempfile
import threading
import unittest
from unittest.mock import patch

SOURCE = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("demo_deploy", SOURCE / "tools/deploy.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
A, B = "a" * 40, "b" * 40


class FakeDocker:
    def __init__(self):
        self.calls = []
        self.failed_health = set()
        self.failed_build = False

    def run(self, release, commit, *args):
        self.calls.append((commit, args))
        if self.failed_build and args[0] == "build":
            raise RuntimeError("Simulated image build failure")

    def ready(self, commit):
        return commit not in self.failed_health


class DeploymentTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.folder = Path(self.temp.name)
        self.artifact = self.folder / "artifact"
        self.artifact.mkdir()
        for name in module.FILES:
            destination = self.artifact / name
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(SOURCE / name, destination)
        self.manifest(A)
        self.docker = FakeDocker()
        self.deployment = module.Deployment(self.folder / "installed", self.docker)

    def manifest(self, commit):
        hashes = {name: hashlib.sha256((self.artifact/name).read_bytes()).hexdigest() for name in module.FILES}
        (self.artifact / "artifact.json").write_text(json.dumps({"service": module.SERVICE, "commit": commit, "files": hashes}))

    def deploy_a(self):
        self.deployment.deploy(self.artifact, A)

    def deploy_b(self):
        self.manifest(B)
        self.deployment.deploy(self.artifact, B)

    def test_success_stores_exact_current_and_previous(self):
        self.deploy_a()
        self.assertEqual(self.deployment.pointer("current"), A)
        self.assertEqual(self.deployment.pointer("previous"), "")
        self.deploy_b()
        self.assertEqual(self.deployment.pointer("current"), B)
        self.assertEqual(self.deployment.pointer("previous"), A)

    def test_repeat_same_commit_keeps_rollback_target(self):
        self.deploy_a()
        self.deploy_b()
        self.deploy_b()
        self.assertEqual(self.deployment.pointer("previous"), A)

    def test_corrupt_artifact_never_touches_docker(self):
        (self.artifact / "src/app.mjs").write_text("tampered")
        with self.assertRaisesRegex(ValueError, "checksum"):
            self.deploy_a()
        self.assertEqual(self.docker.calls, [])

    def test_wrong_commit_rejected_before_docker(self):
        with self.assertRaisesRegex(ValueError, "mismatch"):
            self.deployment.deploy(self.artifact, B)
        self.assertEqual(self.docker.calls, [])

    def test_unexpected_secret_file_rejected(self):
        (self.artifact / ".env").write_text("DO_NOT_SHIP=example")
        with self.assertRaisesRegex(ValueError, "Unexpected"):
            self.deploy_a()

    def test_missing_file_rejected(self):
        (self.artifact / "compose.yaml").unlink()
        with self.assertRaisesRegex(ValueError, "missing"):
            self.deploy_a()

    def test_existing_commit_cannot_be_replaced(self):
        self.deploy_a()
        self.docker.calls.clear()
        (self.artifact / "src/content.mjs").write_text("different code under the same commit")
        self.manifest(A)
        with self.assertRaisesRegex(ValueError, "refusing"):
            self.deploy_a()
        self.assertEqual(self.docker.calls, [])

    def test_failed_build_keeps_running_release(self):
        self.deploy_a()
        self.docker.calls.clear()
        self.docker.failed_build = True
        with self.assertRaisesRegex(RuntimeError, "build failure"):
            self.deploy_b()
        self.assertEqual(self.deployment.pointer("current"), A)
        self.assertFalse(any(args[0] == "up" for _, args in self.docker.calls))

    def test_failed_health_restores_previous_image_without_rebuild(self):
        self.deploy_a()
        self.docker.failed_health.add(B)
        with self.assertRaisesRegex(RuntimeError, "Deployment failed"):
            self.deploy_b()
        self.assertEqual(self.deployment.pointer("current"), A)
        self.assertEqual(self.docker.calls[-1], (A, ("up", "-d", "--no-build", "--remove-orphans")))
        event = json.loads((self.deployment.root / "deployments.jsonl").read_text().splitlines()[-1])
        self.assertTrue(event["restored"])

    def test_failed_first_deploy_stops_failed_service(self):
        self.docker.failed_health.add(A)
        with self.assertRaises(RuntimeError):
            self.deploy_a()
        self.assertEqual(self.docker.calls[-1], (A, ("down",)))
        self.assertEqual(self.deployment.pointer("current"), "")

    def test_explicit_rollback_swaps_successful_pointers(self):
        self.deploy_a()
        self.deploy_b()
        self.docker.calls.clear()
        self.deployment.rollback()
        self.assertEqual(self.deployment.pointer("current"), A)
        self.assertEqual(self.deployment.pointer("previous"), B)
        self.assertFalse(any(args[0] == "build" for _, args in self.docker.calls))

    def test_failed_manual_rollback_recovers_current(self):
        self.deploy_a()
        self.deploy_b()
        self.docker.failed_health.add(A)
        with self.assertRaisesRegex(RuntimeError, "Rollback target failed"):
            self.deployment.rollback()
        self.assertEqual(self.deployment.pointer("current"), B)
        self.assertEqual(self.docker.calls[-1][0], B)

    def test_invalid_version_is_not_a_release_path(self):
        with self.assertRaises(ValueError):
            self.deployment.rollback("../../other-service")

    def test_health_requires_this_service_exact_version_and_ok(self):
        class Handler(BaseHTTPRequestHandler):
            data = {}
            def do_GET(self):
                self.send_response(200)
                self.end_headers()
                self.wfile.write(json.dumps(self.data).encode())
            def log_message(self, *_args):
                pass
        server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            with patch.object(module, "HEALTH", f"http://127.0.0.1:{server.server_port}/health"), patch.dict(os.environ, MB_DEMO_HEALTH_ATTEMPTS="1"):
                for data in [{"status":"ok","version":A}, {"status":"ok","version":B,"service":module.SERVICE}, {"status":"failed","version":A,"service":module.SERVICE}]:
                    Handler.data = data
                    self.assertFalse(module.Docker().ready(A))
                Handler.data = {"status":"ok","version":A,"service":module.SERVICE}
                self.assertTrue(module.Docker().ready(A))
        finally:
            server.shutdown()
            server.server_close()
            thread.join()

    def test_existing_online_root_is_not_allowed(self):
        with self.assertRaises(ValueError):
            module.Deployment("/opt/mortal-blade", self.docker)


if __name__ == "__main__":
    unittest.main()
