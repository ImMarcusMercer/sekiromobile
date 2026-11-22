"""Run real separate-process ENet loopback checks; not a two-phone test."""
import argparse
import pathlib
import subprocess
import time

parser = argparse.ArgumentParser()
parser.add_argument("--godot", required=True)
parser.add_argument("--output", default="builds/validation/task5")
args = parser.parse_args()
root = pathlib.Path(__file__).resolve().parents[1]
output = pathlib.Path(args.output).resolve()
output.mkdir(parents=True, exist_ok=True)
processes = []


def launch(name, role, port, dedicated=False):
    path = output / (name + ".txt")
    handle = path.open("w", encoding="utf-8")
    command = [args.godot, "--headless", "--path", str(root), "--script",
               "tests/lan_transport_smoke.gd", "--", "--role", role,
               "--test-port", str(port)]
    if dedicated:
        command.append("--dedicated-test")
    process = subprocess.Popen(command, stdout=handle, stderr=subprocess.STDOUT)
    processes.append((process, handle, path))
    return process, path


def until(path, marker, seconds=12):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        data = path.read_text(encoding="utf-8", errors="replace")
        if "SCRIPT ERROR" in data or "FAIL " in data:
            raise RuntimeError(data)
        if marker in data:
            return
        time.sleep(.05)
    raise RuntimeError(f"Timed out waiting for {marker}: {path.read_text()}")


def finish(process, path):
    code = process.wait(timeout=22)
    data = path.read_text(encoding="utf-8", errors="replace")
    if code or "PASS LAN" not in data or "SCRIPT ERROR" in data or "ERROR:" in data:
        raise RuntimeError(f"{path.name} exit {code}\n{data}")
    print(path.name + ": PASS", flush=True)


try:
    finish(*launch("unit", "unit", 17777))
    finish(*launch("unreachable", "timeout", 17777))
    for dedicated, port in [(False, 17778), (True, 17779)]:
        prefix = "dedicated" if dedicated else "phone_host_topology"
        host, host_log = launch(prefix + "_host", "host", port, dedicated)
        until(host_log, "LISTENING")
        finish(*launch(prefix + "_mismatch", "mismatch", port))
        guests = [launch(prefix + "_guest1", "guest", port, dedicated)]
        if dedicated:
            guests.append(launch(prefix + "_guest2", "guest", port, True))
        until(host_log, "READY_CONFIRMED")
        finish(*launch(prefix + "_full", "extra", port))
        for guest in guests:
            finish(*guest)
        finish(host, host_log)
    # Exercise the real --server startup branch, then terminate only our
    # owned server process to simulate a host disappearing.
    cli_log = output / "cli_server.txt"
    cli_handle = cli_log.open("w", encoding="utf-8")
    cli = subprocess.Popen([args.godot, "--headless", "--path", str(root),
                            "--", "--server", "--bind", "127.0.0.1", "--port", "17780"],
                           stdout=cli_handle, stderr=subprocess.STDOUT)
    processes.append((cli, cli_handle, cli_log))
    until(cli_log, "LAN server:")
    observer = launch("host_disconnect", "observe_disconnect", 17780)
    until(observer[1], "GUEST_JOINED")
    cli.terminate()
    cli.wait(timeout=5)
    finish(*observer)
    print("PASS: real ENet loopback transport for both LAN topologies; Android hardware not tested")
finally:
    for process, handle, path in processes:
        if process.poll() is None:
            process.terminate()
            process.wait(timeout=5)
        handle.close()
