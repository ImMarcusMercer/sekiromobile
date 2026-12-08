#!/usr/bin/env bash
set -euo pipefail
root=${MB_DEMO_ROOT:-/opt/mortal-blade-local-demo}
[[ "$root" == /* && "$root" != / && "$root" != /opt/mortal-blade ]] || { echo 'Use a separate absolute demo deployment directory'; exit 1; }
mkdir -p "$root"
exec 9>"$root/deploy.lock"
flock -w 300 9
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
exec python3 "$script_dir/deploy.py" --root "$root" "$@"
