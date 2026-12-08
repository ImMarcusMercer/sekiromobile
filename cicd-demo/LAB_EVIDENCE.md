# Lab evidence - fill with actual runs

This Node service follows the lab's web-service example independently from Mortal Blade's gameplay. It does not establish working internet multiplayer. Confirm instructor acceptance of Kali/VMware and the existing repository name before submitting.

## Test A - accepted change deploys automatically

1. On the development computer, create a branch from current `master`.
2. Edit the message in `cicd-demo/src/content.mjs`.
3. Run `npm ci`, `npm run lint`, `npm test` inside `cicd-demo`.
4. Commit, push, open a PR. Capture green `local-demo-test` and skipped deploy for the PR.
5. Merge. Start timing at the merge and stop when the deployment job confirms exact-commit health.
6. Refresh `http://127.0.0.1:18081` inside Kali. Capture the changed message and full commit, together with the matching Actions run.

The original game workflow can also run; do not confuse its APK/server jobs with the separate **Local CI-CD Demo** workflow.

## Test B - a failing test blocks the change

Create a throwaway branch. Change `add()` in `src/app.mjs` to subtract instead of add. Open a PR and capture the failing arithmetic/HTTP checks and blocked merge. Verify the deployed commit is unchanged. Close the PR **without merging**. Do not bypass branch protection or modify gameplay to demonstrate a failure.

## Test C - bad presentation release and rollback

Use a harmless message change such as `BROKEN PRESENTATION RELEASE` that passes functional tests. Merge and show it live. Then:

- **Pipeline rollback:** revert that specific change on a branch, open a PR, wait for checks, merge, and verify the restored message with a new commit ID.
- **Emergency image rollback:** use the README rollback command to restore a previously installed image without rebuilding. Record the restored commit and time. Ensure the Git source is corrected as well.

Do not introduce real data loss, break multiplayer or damage production to perform this demonstration.

## Five deployment measurements

| Run | Actions URL | Merge commit | Merge time | Exact-commit health confirmed | Merge-to-live duration | Outcome / evidence |
|---|---|---|---|---|---|---|
| 1 | | | | | | |
| 2 | | | | | | |
| 3 | | | | | | |
| 4 | | | | | | |
| 5 | | | | | | |

Record units, mean and range and plot the actual measurements. Include queues and overlapping jobs in elapsed wall time. Do not sum parallel job durations or substitute the local deployment script's shorter operation timing.

## Checkpoint and submission checklist

- Tool versions and SSH Git push evidence.
- Local app, tests/lint, repository and hosted CI screenshots.
- Docker hello-world and manual page (`APP_VERSION=manual`), then stop the manual project.
- Runner Idle after reboot; successful automated deployment; page/health matching its commit.
- Tests A/B/C and rollback evidence; five actual timings; active branch rules.
- Diagram and README; all required checkpoint screenshots; no secrets in Git.
- IEEE 4-6 page paper, with figures/references included and appendix excluded from that page count; at least 10 sources, 5 recent; actual results, guide-question answers and AI-use acknowledgment.
- Agreed repository naming; tagged GitHub release with the paper attached; Classroom links/PDF/private comment and Turned in status; two-minute live demonstration.

This file is a worksheet, not a completed submission or claim of instructor acceptance. Do not rename the production game repository or overwrite an existing release tag merely to fill the worksheet.
