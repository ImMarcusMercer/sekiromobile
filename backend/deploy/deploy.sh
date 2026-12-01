#!/usr/bin/env bash
# Run on an isolated Linux staging VM. Never execute for pull requests.
set -euo pipefail
artifact=$(realpath "${1:?Pass the downloaded server artifact directory}")
commit=${2:?Pass the exact expected commit SHA}
[[ "$commit" =~ ^[a-f0-9]{40}$ ]] || { echo 'Invalid commit'; exit 1; }
root=${MB_DEPLOY_ROOT:-/opt/mortal-blade}
secrets="$root/private/.env"
[[ -f "$secrets" ]] || { echo 'Configure /opt/mortal-blade/private/.env first'; exit 1; }
if grep -q 'REPLACE' "$secrets"; then echo 'Replace all example configuration values'; exit 1; fi
mkdir -p "$root/releases"
exec 9>"$root/deploy.lock"
flock -n 9 || { echo 'Another deployment is active'; exit 1; }
python3 - "$artifact" "$commit" <<'PY'
import hashlib,json,pathlib,sys
root=pathlib.Path(sys.argv[1]); info=json.loads((root/'build-info.json').read_text())
assert info['commit']==sys.argv[2], 'Artifact commit mismatch'
with (root/'MortalBlade.x86_64').open('rb') as stream:
    assert hashlib.file_digest(stream,'sha256').hexdigest()==info['sha256'], 'Server checksum mismatch'
PY
release="$root/releases/$commit"
if [[ ! -d "$release" ]]; then
  mkdir "$release"
  cp -a "$artifact/." "$release/"
fi
chmod 755 "$release/MortalBlade.x86_64"
export APP_VERSION="$commit"
compose=(docker compose -p mortal-blade --env-file "$secrets" -f "$release/deploy/compose.yaml")
"${compose[@]}" config --quiet
"${compose[@]}" build game nakama
previous=''
if [[ -f "$root/current" ]]; then previous=$(cat "$root/current"); fi
rollback() {
  trap - ERR
  if [[ "$previous" =~ ^[a-f0-9]{40}$ ]] && [[ -f "$root/releases/$previous/deploy/compose.yaml" ]]; then
    echo "Deployment failed; restoring $previous"
    APP_VERSION="$previous" docker compose -p mortal-blade --env-file "$secrets" -f "$root/releases/$previous/deploy/compose.yaml" up -d --no-build --remove-orphans
  else
    echo 'First deployment failed; no previous version exists. Inspect services on the VM.'
  fi
  exit 1
}
trap rollback ERR
"${compose[@]}" up -d --no-build --remove-orphans
healthy=false
for attempt in $(seq 1 "${MB_HEALTH_ATTEMPTS:-60}"); do
  if curl --max-time 3 -fsS http://127.0.0.1:18080/health 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["status"]=="ok" and d["version"]==sys.argv[1] and len(d["rules_fingerprint"])==64' "$commit" 2>/dev/null && "${compose[@]}" exec -T nakama /nakama/nakama healthcheck >/dev/null 2>&1; then
    healthy=true
    break
  fi
  sleep "${MB_HEALTH_INTERVAL:-3}"
done
[[ "$healthy" == true ]] || { echo 'Admission/version readiness check failed'; false; }
printf '%s\n' "$previous" > "$root/previous.tmp"
mv "$root/previous.tmp" "$root/previous"
printf '%s\n' "$commit" > "$root/current.tmp"
mv "$root/current.tmp" "$root/current"
trap - ERR
echo "Deployed $commit; authenticated admission is ready. Cross-network phone testing is still required."
