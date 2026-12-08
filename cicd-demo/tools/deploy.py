"""Local-demo deployment only. No game server, credentials, public DNS or TLS required."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time
import urllib.error
import urllib.request

SERVICE = "mortal-blade-local-demo"
HEALTH = "http://127.0.0.1:18081/health"
FILES = {"Dockerfile", ".dockerignore", "compose.yaml", "package.json", "package-lock.json",
         "src/app.mjs", "src/content.mjs", "src/server.mjs", "tools/deploy.sh", "tools/deploy.py"}


def valid_commit(value):
    if not re.fullmatch(r"[a-f0-9]{40}", value or ""):
        raise ValueError("A complete 40-character Git commit SHA is required")
    return value


def verify_artifact(folder, commit):
    valid_commit(commit)
    folder = Path(folder)
    if not folder.is_dir() or folder.is_symlink():
        raise ValueError("Artifact must be a real directory")
    entries = list(folder.rglob("*"))
    if any(path.is_symlink() for path in entries):
        raise ValueError("Artifact links are not allowed")
    actual = {path.relative_to(folder).as_posix() for path in entries if path.is_file()}
    if actual != FILES | {"artifact.json"}:
        raise ValueError("Unexpected or missing artifact files")
    info = json.loads((folder / "artifact.json").read_text())
    if info.get("service") != SERVICE or info.get("commit") != commit or set(info.get("files", {})) != FILES:
        raise ValueError("Artifact service, commit or file list mismatch")
    for name, expected in info["files"].items():
        if not re.fullmatch(r"[a-f0-9]{64}", expected):
            raise ValueError("Invalid artifact hash")
        with (folder / name).open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        if digest != expected:
            raise ValueError("Artifact checksum mismatch: " + name)
    return info


class Docker:
    def run(self, release, commit, *arguments):
        env = dict(os.environ, APP_VERSION=commit)
        subprocess.run(["docker", "compose", "-p", SERVICE, "-f", str(release / "compose.yaml"),
                        *arguments], env=env, check=True)

    def ready(self, commit):
        attempts = int(os.environ.get("MB_DEMO_HEALTH_ATTEMPTS", "30"))
        interval = float(os.environ.get("MB_DEMO_HEALTH_INTERVAL", "2"))
        for attempt in range(attempts):
            try:
                with urllib.request.urlopen(HEALTH, timeout=2) as response:
                    data = json.load(response)
                    if response.status == 200 and data.get("status") == "ok" and data.get("service") == SERVICE and data.get("version") == commit:
                        return True
            except (OSError, ValueError, urllib.error.URLError):
                pass
            if attempt + 1 < attempts:
                time.sleep(interval)
        return False


class Deployment:
    def __init__(self, root, docker=None):
        self.root = Path(root).resolve()
        if self.root == Path(self.root.anchor) or self.root == Path("/opt/mortal-blade").resolve():
            raise ValueError("Use a separate local-demo deployment directory")
        self.releases = self.root / "releases"
        self.releases.mkdir(parents=True, exist_ok=True)
        self.docker = docker or Docker()

    def pointer(self, name):
        path = self.root / name
        return valid_commit(path.read_text().strip()) if path.exists() and path.read_text().strip() else ""

    def write_pointer(self, name, value):
        path = self.root / name
        temporary = path.with_suffix(".tmp")
        temporary.write_text(value + "\n")
        os.replace(temporary, path)

    def event(self, event, commit, started, **details):
        data = {"event": event, "commit": commit, "time_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                "server_operation_seconds": round(time.monotonic() - started, 3), **details}
        with (self.root / "deployments.jsonl").open("a", encoding="utf-8") as log:
            log.write(json.dumps(data) + "\n")
        print(json.dumps(data), flush=True)

    def stage(self, artifact, commit):
        expected = verify_artifact(artifact, commit)
        release = self.releases / commit
        if release.exists():
            if verify_artifact(release, commit) != expected:
                raise ValueError("Existing commit release differs; refusing to replace it")
        else:
            # A temporary sibling is atomically renamed only after verification.
            with tempfile.TemporaryDirectory(prefix=".stage-", dir=self.releases) as temporary:
                stage = Path(temporary) / "release"
                shutil.copytree(artifact, stage)
                verify_artifact(stage, commit)
                os.replace(stage, release)
        return release

    def restore(self, commit):
        release = self.releases / valid_commit(commit)
        verify_artifact(release, commit)
        self.docker.run(release, commit, "up", "-d", "--no-build", "--remove-orphans")
        if not self.docker.ready(commit):
            raise RuntimeError("Restored version did not become healthy: " + commit)

    def deploy(self, artifact, commit):
        started = time.monotonic()
        previous = self.pointer("current")
        release = self.stage(artifact, commit)  # Reject tampering before touching Docker.
        self.docker.run(release, commit, "config", "--quiet")
        self.docker.run(release, commit, "build", "--pull", "demo")
        try:
            self.docker.run(release, commit, "up", "-d", "--no-build", "--remove-orphans")
            if not self.docker.ready(commit):
                raise RuntimeError("Health check did not confirm the exact deployed commit")
        except Exception as failure:
            restored = False
            try:
                if previous:
                    self.restore(previous)
                    restored = True
                else:
                    self.docker.run(release, commit, "down")
            except Exception as rollback_failure:
                print("Recovery also failed: " + str(rollback_failure), flush=True)
            self.event("deployment_failed", commit, started, previous=previous, restored=restored)
            raise RuntimeError("Deployment failed; check the recovery result above") from failure
        if previous != commit:
            self.write_pointer("previous", previous)
        self.write_pointer("current", commit)
        self.event("deployed", commit, started, previous=previous)

    def rollback(self, target=None):
        started = time.monotonic()
        current = self.pointer("current")
        target = valid_commit(target or self.pointer("previous"))
        try:
            self.restore(target)
        except Exception as failure:
            recovered = False
            if current and current != target:
                try:
                    self.restore(current)
                    recovered = True
                except Exception as recovery_failure:
                    print("Recovery also failed: " + str(recovery_failure), flush=True)
            self.event("rollback_failed", target, started, previous=current, restored=recovered)
            raise RuntimeError("Rollback target failed; check the recovery result above") from failure
        if target != current:
            self.write_pointer("previous", current)
        self.write_pointer("current", target)
        self.event("rolled_back", target, started, previous=current)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", required=True, type=Path)
    commands = parser.add_subparsers(dest="command", required=True)
    deploy = commands.add_parser("deploy")
    deploy.add_argument("artifact", type=Path)
    deploy.add_argument("commit", type=valid_commit)
    rollback = commands.add_parser("rollback")
    rollback.add_argument("--to", type=valid_commit)
    args = parser.parse_args()
    if not args.root.is_absolute():
        parser.error("Deployment root must be an absolute path")
    controller = Deployment(args.root)
    if args.command == "deploy":
        controller.deploy(args.artifact.resolve(), args.commit)
    else:
        controller.rollback(args.to)


if __name__ == "__main__":
    main()
