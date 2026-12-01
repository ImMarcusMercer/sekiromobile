"""Isolated native Windows Nakama/PostgreSQL integration test; no global services.

Uses the existing PostgreSQL binaries, a private cluster in ignored builds/, and
an official pinned Nakama release. All listeners bind loopback. Stops owned
processes on completion. Never reads the user's existing PostgreSQL databases.
"""
import argparse
import hashlib
import json
import os
import pathlib
import secrets
import subprocess
import tarfile
import time
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
VERSION = "3.42.0"
ARCHIVE_SHA256 = "79384b422fd1991d3d83985684579ad046d904c143ebda784f35dfe3e14068ae"
URL = f"https://github.com/heroiclabs/nakama/releases/download/v{VERSION}/nakama-{VERSION}-windows-amd64.tar.gz"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--postgres-bin", default=r"C:\Program Files\PostgreSQL\17\bin")
    parser.add_argument("--db-port", type=int, default=15432)
    parser.add_argument("--http-port", type=int, default=17350)
    parser.add_argument("--rooms", action="store_true", help="Also test room allocation, tickets and real ENet admission")
    parser.add_argument("--online-menu", action="store_true", help="Also exercise graphical account/room/menu flow")
    args = parser.parse_args()
    if args.online_menu: args.rooms = True
    if os.name != "nt":
        parser.error("This native runner targets Windows; use backend/compose.yaml on Linux")
    pg = pathlib.Path(args.postgres_bin)
    if not (pg / "initdb.exe").is_file():
        parser.error("PostgreSQL initdb/pg_ctl binaries are required")
    output = ROOT / "builds/online"
    binaries = output / "tools"
    binaries.mkdir(parents=True, exist_ok=True)
    archive = binaries / f"nakama-{VERSION}-windows-amd64.tar.gz"
    if not archive.exists():
        urllib.request.urlretrieve(URL, archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest() != ARCHIVE_SHA256:
        raise RuntimeError("Nakama archive hash mismatch")
    with tarfile.open(archive) as package:
        member = next(item for item in package.getmembers() if item.name == "nakama.exe")
        expected_exe = hashlib.sha256(package.extractfile(member).read()).digest()
        cached = binaries / "nakama.exe"
        if not cached.exists() or hashlib.sha256(cached.read_bytes()).digest() != expected_exe:
            package.extractall(binaries, filter="data")
    # New cluster per run: no trust in a previously generated configuration or PID.
    run = output / ("run-" + secrets.token_hex(5))
    run.mkdir()
    cluster = run / "postgres"
    password = secrets.token_hex(24)
    password_file = run / "db-password.txt"
    password_file.write_text(password, encoding="ascii")
    db_address = f"mortalblade:{password}@127.0.0.1:{args.db_port}/nakama"
    flags = subprocess.CREATE_NO_WINDOW
    pg_env = dict(os.environ, PGPASSWORD=password)
    log = (run / "services.log").open("w", encoding="utf-8")
    backend = None
    pg_started = False
    runtime_key = secrets.token_hex(32)
    join_key = secrets.token_hex(32)

    def command(argv, **kwargs):
        return subprocess.run([str(x) for x in argv], check=True, creationflags=flags,
                              stdout=log, stderr=subprocess.STDOUT, timeout=45, **kwargs)

    try:
        command([pg/"initdb.exe", "-D", cluster, "-U", "mortalblade", "-A", "scram-sha-256",
                 "--pwfile", password_file, "--encoding=UTF8", "--locale=C"])
        command([pg/"pg_ctl.exe", "-D", cluster, "-l", run/"postgres.log", "-w", "start",
                 "-o", f"-h 127.0.0.1 -p {args.db_port}"])
        pg_started = True
        command([pg/"createdb.exe", "-h", "127.0.0.1", "-p", str(args.db_port),
                 "-U", "mortalblade", "nakama"], env=pg_env)
        executable = binaries / "nakama.exe"
        command([executable, "migrate", "up", "--database.address", db_address])
        # Native flags mirror Compose; no database/admin/session secrets in game files.
        backend = subprocess.Popen([str(executable), "--name", "mb-test",
            "--config", str(ROOT/"backend/local.yml"),
            "--runtime.path", str(ROOT/"backend/modules"),
            "--database.address", db_address,
            "--socket.address", "127.0.0.1", "--socket.port", str(args.http_port),
            "--console.address", "127.0.0.1", "--console.port", str(args.http_port+1),
            "--console.password", secrets.token_hex(24),
            "--session.encryption_key", secrets.token_hex(32),
            "--session.refresh_encryption_key", secrets.token_hex(32),
            "--runtime.http_key", runtime_key,
            "--runtime.env", "MB_SERVER_IDS=fixture-1,local-1",
            "--runtime.env", "MB_JOIN_SIGNING_KEY="+join_key],
            creationflags=flags, stdout=log, stderr=subprocess.STDOUT)
        endpoint = f"http://127.0.0.1:{args.http_port}"
        deadline = time.monotonic() + 25
        while time.monotonic() < deadline:
            if backend.poll() is not None:
                raise RuntimeError(f"Nakama exited; inspect local log {run/'services.log'}")
            try:
                with urllib.request.urlopen(endpoint + "/healthcheck", timeout=1) as response:
                    if response.status == 200:
                        break
            except OSError:
                time.sleep(0.2)
        else:
            raise RuntimeError("Nakama health check timed out")
        env = dict(os.environ, MB_TEST_BACKEND=endpoint, MB_TEST_PASSWORD=secrets.token_hex(20),
                   MB_TEST_SUFFIX=secrets.token_hex(5))
        with (run / "godot.log").open("w", encoding="utf-8") as godot_log:
            completed = subprocess.run([args.godot,"--headless","--path",str(ROOT),"--script",
                "res://tests/online_backend_smoke.gd"], stdout=godot_log,
                stderr=subprocess.STDOUT, env=env, timeout=70, creationflags=flags)
        text = (run/"godot.log").read_text(encoding="utf-8")
        passed = completed.returncode == 0 and "PASS real Nakama" in text and "ERROR:" not in text and "WARNING:" not in text
        pg_version = subprocess.check_output([str(pg/"postgres.exe"),"--version"],text=True,creationflags=flags).strip()
        receipt = {"passed":passed and not args.rooms,"backend_passed":passed,"nakama":VERSION,"postgres":pg_version,
                   "archive_sha256":ARCHIVE_SHA256,"topology":"loopback isolated native services",
                   "internet_test":False,"godot_log":str((run/"godot.log").relative_to(ROOT))}
        (output/"backend-result.json").write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
        print(text)
        if not passed:
            raise RuntimeError(f"Backend integration failed; see {run/'godot.log'}")
        if args.rooms:
            room_env = dict(os.environ, MB_BACKEND_URL=endpoint, MB_BACKEND_RUNTIME_KEY=runtime_key,
                            MB_TEST_SIGNING_KEY=join_key, MB_LOCAL_DEVELOPMENT="1")
            with (run/"rooms.log").open("w",encoding="utf-8") as room_log:
                rooms = subprocess.run([os.sys.executable,str(ROOT/"tools/test_online_rooms.py"),
                    "--godot",args.godot,"--output",str(run),*(["--menu"] if args.online_menu else [])],env=room_env,
                    stdout=room_log,stderr=subprocess.STDOUT,creationflags=flags,timeout=240 if args.online_menu else 150)
            room_text = (run/"rooms.log").read_text(encoding="utf-8")
            print(room_text)
            rooms_passed = rooms.returncode == 0 and "PASS private rooms ENet" in room_text and "ERROR:" not in room_text and "WARNING:" not in room_text
            if args.online_menu:
                rooms_passed = rooms_passed and "PASS private rooms menu" in room_text and "online-ui-cancel.log: PASS" in room_text
            receipt["rooms_tested"] = True
            receipt["menu_tested"] = args.online_menu
            receipt["rooms_passed"] = rooms_passed
            receipt["rooms_log"] = str((run/"rooms.log").relative_to(ROOT))
            receipt["passed"] = passed and rooms_passed
            (output/"backend-result.json").write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
            if not rooms_passed:
                raise RuntimeError(f"Private room integration failed; see {run/'rooms.log'}")
        print(f"PASS local backend integration; receipt: {output/'backend-result.json'}")
    finally:
        if backend is not None and backend.poll() is None:
            backend.terminate()
            backend.wait(timeout=15)
        if pg_started:
            subprocess.run([str(pg/"pg_ctl.exe"),"-D",str(cluster),"-w","stop","-m","fast"],
                           stdout=log,stderr=subprocess.STDOUT,creationflags=flags,timeout=20)
        password_file.unlink(missing_ok=True)
        log.close()


if __name__ == "__main__":
    main()
