"""Bounded Godot CI checks. Fail even when a GDScript assertion exits with code 0."""
import argparse
from contextlib import contextmanager
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import time

ROOT = Path(__file__).resolve().parents[2]
TESTS = ["combat_smoke", "campaign_smoke", "combat_authority_smoke",
         "arsenal_network_smoke", "sweep_counter_smoke", "boss_reference_pressure_smoke",
         "oath_storm_gun_smoke", "enemy_block_protection_smoke", "online_transport_smoke",
         "menu_overhaul_smoke", "menu_layout_overhaul", "store_smoke", "menu_rotation_smoke", "online_menu_smoke", "menu_cinematic_smoke", "menu_background_smoke", "menu_art_preview_smoke",
         "tutorial_demo_smoke", "posture_roll_recovery_smoke", "battle_results_smoke"]
ERROR = re.compile(r"SCRIPT ERROR:|Parse Error:|Assertion failed|Failed to load script|Error loading", re.I)


def classify(returncode, output, require_pass=True):
    failed = ERROR.search(output) or (not require_pass and re.search(r"^ERROR:", output, re.M))
    return returncode == 0 and not failed and (not require_pass or "PASS" in output)


def isolated_environment(directory):
    env = os.environ.copy()
    for key in ["APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"]:
        location = directory / key
        location.mkdir(parents=True, exist_ok=True)
        env[key] = str(location)
    return env


@contextmanager
def runtime_import_scope():
    # Research scenes have intentionally missing/quarantined source models.
    # Do not turn those into dependencies of a clean runtime checkout.
    created = []
    try:
        for folder in ["docs", "labs", "art_source", "art_sources", "asset_staging", "scenes/visual_tests"]:
            path = ROOT / folder / ".gdignore"
            if path.parent.exists() and not path.exists():
                path.write_text("", encoding="utf-8")
                created.append(path)
        yield
    finally:
        for path in created:
            path.unlink(missing_ok=True)


def execute(command, log, timeout, env=None, require_pass=True):
    start = time.monotonic()
    timed_out = False
    process = subprocess.Popen(command, cwd=ROOT, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               text=True, encoding="utf-8", errors="replace",
                               start_new_session=os.name != "nt",
                               creationflags=subprocess.CREATE_NEW_PROCESS_GROUP if os.name == "nt" else 0)
    try:
        stdout, stderr = process.communicate(timeout=timeout)
        output, code = stdout + stderr, process.returncode
    except subprocess.TimeoutExpired:
        timed_out = True
        if os.name == "nt":
            subprocess.run(["taskkill", "/PID", str(process.pid), "/T", "/F"], capture_output=True)
        else:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
        stdout, stderr = process.communicate()
        output, code = stdout + stderr + "\nCI TIMEOUT\n", -1
    log.write_text(output, encoding="utf-8")
    passed = not timed_out and classify(code, output, require_pass)
    record = {"name": log.stem, "passed": bool(passed), "exit_code": code,
              "timeout": timed_out, "seconds": round(time.monotonic() - start, 3)}
    print(json.dumps(record), flush=True)
    if not passed:
        print(output[-9000:], flush=True)
    return record


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--import-only", action="store_true")
    parser.add_argument("--skip-import", action="store_true")
    parser.add_argument("--test", choices=TESTS, action="append")
    args = parser.parse_args()
    output = ROOT / "builds/ci/checks"
    output.mkdir(parents=True, exist_ok=True)
    results = []
    if not args.skip_import:
        with runtime_import_scope():
            results.append(execute([args.godot, "--headless", "--path", str(ROOT), "--editor", "--import"],
                                   output / "import.log", 900, require_pass=False))
        if not results[-1]["passed"]:
            (output / "results.json").write_text(json.dumps(results, indent=2))
            raise SystemExit(1)
    if not args.import_only:
        for test in args.test or TESTS:
            results.append(execute([args.godot, "--headless", "--path", str(ROOT),
                                    "--script", f"res://tests/{test}.gd"], output / (test + ".log"), 120,
                                   isolated_environment(output / "profiles" / test)))
    (output / "results.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
    raise SystemExit(0 if all(row["passed"] for row in results) else 1)


if __name__ == "__main__":
    main()
