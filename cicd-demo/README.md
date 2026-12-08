# Mortal Blade - Local CI/CD Demonstration

This is an independent Node.js presentation service for the ITSD 85 CI/CD lab. It displays a visible message, the deployed commit and a `/health` endpoint. It does **not** host multiplayer, modify the game, install APKs on phones or publish to Google Play.

## Separation from the existing online flow

| | This demonstration | Existing online deployment |
|---|---|---|
| Source | `cicd-demo/` | `backend/`, Godot server |
| Workflow | `.github/workflows/local-demo.yml` | `.github/workflows/ci.yml` |
| Enable variable | `MB_ENABLE_LOCAL_DEMO_DEPLOY=true` | `MB_ENABLE_DEPLOY=true` |
| GitHub environment | `local-demo` | `multiplayer-staging` |
| Docker project/image | `mortal-blade-local-demo` | `mortal-blade`, game/Nakama images |
| Deployment folder | `/opt/mortal-blade-local-demo` | `/opt/mortal-blade` |
| Host endpoint | `http://127.0.0.1:18081` | Existing HTTPS/API and UDP settings |
| Domain/certificates | Not required | Existing online requirements retained |

Leave `MB_ENABLE_DEPLOY` unset or false while using this local demonstration. The old workflows, backend and game code are preserved. Existing game CI still runs according to its original triggers. The new workflow independently checks only the demo on every push and PR to master; master pushes can redeploy it when enabled, including commits changing only game files. Running the lightweight check for every PR makes it usable as a required status check without path-filter deadlocks. Adding this service does not waive instructor approval for using the larger game repository instead of the lab's prescribed repository name/tool choices.

## Pipeline diagram

```mermaid
flowchart LR
  A[Edit message or API] --> B[Push branch / open PR]
  B --> C[GitHub hosted runner: npm ci, ESLint, HTTP tests, deployment tests]
  C -->|failure| D[Stop; branch rules block merge]
  C -->|master push succeeds| E[Allowlisted source artifact + commit + hashes]
  E -->|local deployment enabled| F[Kali runner]
  F --> G[Build commit-tagged Docker image]
  G --> H[Start service; verify health and exact commit]
  H -->|failure| I[Restore previous image and fail job]
  H -->|success| J[Update current / previous markers]
```

Pull requests never deploy or execute on the self-hosted runner. Only the successful master push's artifact is downloaded to Kali; the deployment job performs no repository checkout. A manual workflow dispatch runs checks and packages master, but does not deploy. To retry a deployment from a push run, re-run its failed deployment job.

## How to run locally

Use Node.js 24 LTS and npm. From this directory:

```bash
npm ci
npm run lint
npm test
npm start
```

Open `http://127.0.0.1:8080`. The version is `development` until explicitly supplied. On Windows PowerShell, use `npm.cmd` if execution policy blocks `npm.ps1`.

The message to change for the presentation is in **`src/content.mjs`**. The sample `add()` API lives in `src/app.mjs` and is covered by arithmetic tests. No production npm dependencies are required; ESLint is used only during checks. The Docker base is pinned to a Node 24 Alpine manifest digest; update that digest deliberately for base-image security maintenance.

### One manual Docker dry run

On Kali, with Docker and Compose already installed, from this directory:

```bash
APP_VERSION=manual docker compose -p mortal-blade-local-demo-manual up -d --build
curl -fsS http://127.0.0.1:18081/health
```

Open `http://127.0.0.1:18081` **inside Kali**. Save the manual-check screenshot, then stop this manually named project before enabling automatic deployment:

```bash
APP_VERSION=manual docker compose -p mortal-blade-local-demo-manual down
```

The host mapping is deliberately loopback-only. A Windows browser's `localhost` is different from Kali's. If you need the page in Windows, install/start an SSH server in Kali and use Windows OpenSSH forwarding:

```powershell
ssh -N -L 18081:127.0.0.1:18081 marcus@KALI_VM_IP
```

Keep that terminal open, then browse `http://127.0.0.1:18081` in Windows. This is optional; using the Kali browser is sufficient to view the service. No public router ports, public IP, DNS or TLS configuration is used by this demonstration.

## Kali runner setup for automatic deployment

The runner is already registered as a service. Ensure it has all labels:

```text
self-hosted, Linux, X64, mortal-blade-deploy
```

As your normal runner account (`marcus` on the current VM):

```bash
sudo apt update
sudo apt install -y python3 curl util-linux
sudo usermod -aG docker marcus
sudo install -d -m 0755 -o marcus -g marcus /opt/mortal-blade-local-demo
sudo reboot
```

After reboot:

```bash
docker run --rm hello-world
docker compose version
python3 --version
cd ~/actions-runner
sudo ./svc.sh status
```

Python must be 3.11 or newer. Docker access belongs to this dedicated lab VM; do not store Android signing keys on it.

On GitHub:

1. Commit and push these files through your normal reviewed branch/PR process. Nothing here automatically pushes code or modifies repository settings.
2. Create environment **`local-demo`** under Settings > Environments. Restrict its deployment branches to **`master`**. Do not require an interactive reviewer for each deploy if demonstrating unattended deployment.
3. Set repository variable **`MB_ENABLE_LOCAL_DEMO_DEPLOY`** to **`true`**. Keep the older **`MB_ENABLE_DEPLOY`** disabled.
4. Add the **`local-demo-test`** status check to the default branch ruleset after it has appeared in a workflow run. Select its exact displayed name from GitHub's list. Require PRs and passing checks, and block force pushes. The workflow itself also gates demo deployment on its tests.
5. Merge a PR changing `cicd-demo/src/content.mjs`. Open Actions > **Local CI-CD Demo**. Tests run on GitHub; `deploy` runs on Kali after success. PR runs show deployment skipped.
6. Refresh the page in Kali and verify the full commit equals the merged commit.

No `.env`, domain, API credentials or certificates are required for this local flow.

## Verification, health and rollback

On Kali:

```bash
curl -fsS http://127.0.0.1:18081/health
cat /opt/mortal-blade-local-demo/current
cat /opt/mortal-blade-local-demo/previous
```

Deployment verifies service identity, expected commit, exact allowlisted files and SHA-256 hashes before touching Docker. It refuses to replace an existing release with different content under the same commit. It serializes deployments and manual rollback with `flock`, builds before replacing the running service, and checks the exact HTTP version. A failed first deployment stops its failed service. Failed updates attempt to restore the previous image, recheck it, and still report the deployment job as failed.

Emergency rollback without rebuilding:

```bash
current=$(cat /opt/mortal-blade-local-demo/current)
[[ "$current" =~ ^[a-f0-9]{40}$ ]] || exit 1
bash "/opt/mortal-blade-local-demo/releases/$current/tools/deploy.sh" rollback
curl -fsS http://127.0.0.1:18081/health
```

An explicit known release can be selected with `rollback --to FULL_COMMIT_SHA`. The target must already exist locally and pass artifact validation. A successful rollback swaps current/previous pointers. If rollback itself fails, recovery of the formerly current image is attempted and the command fails. Never automatically prune commit-tagged images used for rollback.

Also revert a bad source change through a PR; otherwise the next deployment can bring it back. The local demo has no database or persistent user data. Container restart briefly interrupts this page only; it does not affect the game or the old deployment's containers.

`deployments.jsonl` records actual server-operation durations and outcomes. These durations **exclude GitHub queues, tests and artifact transfer**: they are not the lab's merge-to-live measurements.

## Results and presentation evidence

Use [LAB_EVIDENCE.md](LAB_EVIDENCE.md) for Tests A/B/C, five measured deployments, checkpoint capture and submission instructions. No measured Kali deployment results are supplied until you execute them. [evidence/VALIDATION.md](evidence/VALIDATION.md) records what was tested locally and what remains pending.

## References

- [Node.js 24 test runner](https://nodejs.org/docs/latest-v24.x/api/test.html)
- [Docker Compose readiness](https://docs.docker.com/compose/how-tos/startup-order/)
- [GitHub Linux runner service](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/configure-the-application?platform=linux)
- Local assignment: `lab requirements/ITSD 85 Lab Automated CI CD from Local Dev to GitHub to Deployment Server (1).pdf`.
