"""Exercise deployment success, blocked artifacts and rollback with stubbed Docker/network.

These do not claim container execution; actual Compose/certificate/device tests remain separate.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(os.name == "posix" and shutil.which("bash") and shutil.which("flock"),
                     "Deployment control-flow tests run on the Linux CI runner")
class DeploymentTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.folder = Path(self.temporary.name)
        self.artifact = self.folder / "artifact"
        (self.artifact / "deploy").mkdir(parents=True)
        (self.artifact / "deploy/compose.yaml").write_text("services: {}\n")
        self.commit = "a" * 40
        binary = b"Test-only stub, never executed"
        (self.artifact / "MortalBlade.x86_64").write_bytes(binary)
        self.info = {"commit": self.commit, "sha256": hashlib.sha256(binary).hexdigest()}
        (self.artifact / "build-info.json").write_text(json.dumps(self.info))
        self.deployment = self.folder / "deployment"
        (self.deployment / "private").mkdir(parents=True)
        (self.deployment / "private/.env").write_text("TEST_ONLY=true\n")
        bin_directory = self.folder / "bin"
        bin_directory.mkdir()
        commands = {
            "docker": '#!/bin/sh\nprintf "%s %s\\n" "$APP_VERSION" "$*" >> "$MB_TEST_DOCKER_LOG"\n',
            "curl": '#!/bin/sh\n[ "$MB_TEST_HEALTH" = ok ] || exit 22\nprintf \'{"status":"ok","version":"%s","rules_fingerprint":"%s"}\\n\' "$MB_TEST_COMMIT" "$MB_TEST_RULES"\n',
        }
        for name, content in commands.items():
            path = bin_directory / name
            path.write_text(content)
            path.chmod(0o755)
        self.env = dict(os.environ, PATH=str(bin_directory) + os.pathsep + os.environ["PATH"],
                        MB_DEPLOY_ROOT=str(self.deployment), MB_HEALTH_ATTEMPTS="1", MB_HEALTH_INTERVAL="0",
                        MB_TEST_DOCKER_LOG=str(self.folder / "docker.log"), MB_TEST_HEALTH="ok",
                        MB_TEST_COMMIT=self.commit, MB_TEST_RULES="b" * 64)

    def run_deploy(self):
        return subprocess.run(["bash", str(ROOT / "backend/deploy/deploy.sh"), str(self.artifact), self.commit],
                              env=self.env, text=True, capture_output=True, timeout=10)

    def test_success_records_exact_commit(self):
        result = self.run_deploy()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual((self.deployment / "current").read_text().strip(), self.commit)

    def test_corrupt_artifact_never_restarts_services(self):
        (self.artifact / "MortalBlade.x86_64").write_bytes(b"corrupted")
        result = self.run_deploy()
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.folder / "docker.log").exists())

    def test_failed_readiness_restores_previous_images(self):
        previous = "c" * 40
        old = self.deployment / "releases" / previous / "deploy"
        old.mkdir(parents=True)
        (old / "compose.yaml").write_text("services: {}\n")
        (self.deployment / "current").write_text(previous)
        self.env["MB_TEST_HEALTH"] = "failed"
        result = self.run_deploy()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("restoring " + previous, result.stdout)
        self.assertIn(previous + " compose ", (self.folder / "docker.log").read_text())
        self.assertEqual((self.deployment / "current").read_text(), previous)


if __name__ == "__main__":
    unittest.main()
