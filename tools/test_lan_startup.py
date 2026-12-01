"""Actual ENet startup barrier tests; loader readiness is simulated explicitly."""
import argparse
import pathlib
import subprocess
import time

parser = argparse.ArgumentParser()
parser.add_argument('--godot', required=True)
parser.add_argument('--port-base', type=int, default=17810)
parser.add_argument('--graphical', action='store_true')
parser.add_argument('--controls', action='store_true')
parser.add_argument('--results', action='store_true')
parser.add_argument('--deathblow', action='store_true')
parser.add_argument('--menu', action='store_true')
parser.add_argument('--load-delay-ms',type=int,default=0)
parser.add_argument('--host-load-delay-ms',type=int,default=0)
parser.add_argument('--dedicated-start', action='store_true')
args = parser.parse_args()
if args.deathblow:
    args.results = True
if args.controls or args.menu:
    args.graphical = True
root = pathlib.Path(__file__).resolve().parents[1]
output = root / 'builds/validation/task5/startup'
if args.deathblow:
    output = output / 'deathblow'
elif args.controls:
    output = output / 'controls'
elif args.results:
    output = output / 'results'
elif args.menu:
    output = output / 'menu'
elif args.dedicated_start:
    output = output / 'dedicated_auto'
elif args.graphical:
    output = output / 'graphical'
if args.load_delay_ms:output=output/('slow_'+str(args.load_delay_ms))
if args.host_load_delay_ms:output=output/('host_slow_'+str(args.host_load_delay_ms))
output.mkdir(parents=True, exist_ok=True)
owned = []

def launch(name, port, flags):
    path = output / (name + '.log')
    handle = path.open('w', encoding='utf-8')
    process = subprocess.Popen([args.godot, *([] if args.graphical else ['--headless']), '--path', str(root),
        '--script', 'tests/lan_startup_smoke.gd', '--', '--test-port', str(port), *flags],
        stdout=handle, stderr=subprocess.STDOUT)
    owned.append((process, handle, path))
    return process, path

try:
    for index, (dedicated, stall, world) in enumerate([(False, False, False), (True, False, False), (True, True, False), (False, False, True), (True, False, True)]):
        if args.dedicated_start and index != 4:
            continue
        if args.graphical and index != 3:
            continue
        if args.results and not world:
            continue
        port = args.port_base + index
        flags = (['--dedicated-test'] if dedicated else []) + (['--stall'] if stall else [])
        if world:
            flags.append('--world-test')
        if args.controls:
            flags.append('--controls-test')
        if args.results:
            flags.append('--results-test')
        if args.deathblow:
            flags.append('--deathblow-test')
        if args.menu:
            flags.append('--menu-test')
        if args.load_delay_ms:
            flags.extend(['--load-delay-ms',str(args.load_delay_ms)])
        if args.host_load_delay_ms:
            flags.extend(['--host-load-delay-ms',str(args.host_load_delay_ms)])
        if args.dedicated_start:
            flags.append('--auto-start-test')
        server, log = launch(f'{index}-server', port, ['--host-test', *flags])
        deadline = time.monotonic() + 10
        while 'LISTENING' not in log.read_text(encoding='utf-8'):
            if server.poll() is not None or time.monotonic() > deadline:
                raise RuntimeError(log.read_text(encoding='utf-8'))
            time.sleep(.05)
        clients = [launch(f'{index}-client{slot}', port, flags) for slot in range(2 if dedicated else 1)]
        for process, path in [(server, log), *clients]:
            code = process.wait(timeout=50)
            data = path.read_text(encoding='utf-8')
            if code or 'PASS startup' not in data or 'ERROR:' in data or 'FAIL ' in data:
                raise RuntimeError(f'{path.name}: {code}\n{data}')
            print(path.name + ': PASS', flush=True)
finally:
    for process, handle, _ in owned:
        if process.poll() is None:
            process.terminate()
            process.wait(timeout=5)
        handle.close()
