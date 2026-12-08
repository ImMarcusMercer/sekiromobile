# Validation - 7 December 2026

## Observed locally

- ESLint passed with the locked ESLint 10.16.0 dependency.
- All **8 Node app/HTTP tests passed** using an official Node **24.23.0** Windows runtime, downloaded from nodejs.org with its published SHA-256 verified. Tests also passed on the installed Node 26.7.0 runtime.
- All **15 deployment tests passed on Windows Python and Ubuntu/WSL Python 3.12.3**. These use a fake Docker driver to test artifact rejection, immutable commits, transaction pointers, failed updates, first-deploy cleanup, rollback and failed-rollback recovery. They are **not actual Docker deployment evidence**.
- The readiness test uses a real loopback HTTP server and rejects a wrong service, stale commit and non-ok status.
- Bash syntax checked successfully under Ubuntu/WSL.
- Actual packaging produced ten allowlisted files and a manifest. The Python verifier accepted that artifact. Its all-`a` commit is an explicit test fixture, not a real deployed commit.
- An actual local Node HTTP process returned `/health` and the homepage. [local-preview.png](local-preview.png) is a Chromium screenshot of that process at 1280 x 850, visibly labelled `local-preview-uncommitted`. It is **not a Kali, Docker or GitHub deployment screenshot**.
- Preservation hashes checked all 22 baseline files selected from the existing workflows, backend and core game/export configuration. No baseline file changed. Git changes are restricted to the new directory, new workflow and an LF rule in `.gitattributes`.
- Node 24 Alpine image manifest digest was resolved from Docker's registry and pinned in the Dockerfile. npm dependencies have an integrity-bearing lockfile.

## Still pending on the owner's Kali VM / GitHub

- Docker image build, Compose runtime and container health.
- The new workflow's first hosted execution and artifact transfer to Kali.
- Actual successful deployment and failure recovery with real Docker containers.
- Branch protection, environment/variable setup and instructor acceptance.
- Lab Tests A/B/C, at least five measured merge-to-live runs, rollback timing and final paper/submission.

Docker CLI/daemon were not available in this Windows/WSL workspace. No attempt was made to claim the owner's separate VM had been configured or tested. No commit, push, repository setting change or VM deployment was performed by this implementation.
