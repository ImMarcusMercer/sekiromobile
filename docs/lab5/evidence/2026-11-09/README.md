# Lab 5 assessment evidence - 2026-11-09

Scope: offline desktop/source assessment of the supplied checklist. Online integration is deferred by user instruction; existing extracted audio is temporary and planned for replacement. Neither is recorded as a completed lab requirement.

- `source-build.json`: capture time, full HEAD, dirty-tree diff hash and freshly measured hash of the existing older APK. No rebuild was performed.
- `git-status.txt` and `working-tree-manifest.json`: initial source snapshot including untracked files. Evidence files are excluded from the manifest. Subsequent checklist/project-state edits are documentation changes.
- `source-audit.json`: reproducible source searches for UI/results, networking, permissions, audio provenance and required submission files. No full secret-history or release-license audit is claimed.
- `adb-devices.txt`: no connected devices. Initial daemon startup messages are not a phone-test result.
- `verify_progress.gd` and `progress-test.txt`: five-stage catalog assertions plus the existing isolated progression/save regression.
- `verify_campaign.gd` and `campaign-test.txt`: existing campaign regression with additional isolated checkpoint/settings paths. The underlying test also isolates profile, memories and records. Victories are scripted with reduced enemy HP, not normal-play completion evidence.
- `test-results.json`: exit codes and PASS/error-marker review for both desktop checks.

Both checks ran on Windows with Godot 4.7.2 headless. Only R1.2, R4.5 and R5.5 are checked as verified desktop criteria. No complete R1-R10 group, phone test, airplane-mode flow, manual demo, external playtest or final lab acceptance is claimed.

Reproduce from the project root using the same engine:

```powershell
godot --headless --path . --script docs/lab5/evidence/2026-11-09/verify_progress.gd
godot --headless --path . --script docs/lab5/evidence/2026-11-09/verify_campaign.gd
```

Save new outputs separately when rerunning; do not relabel these logs as later-build evidence.
