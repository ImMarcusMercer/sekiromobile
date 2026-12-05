# 3D automation integration status

## Last Oath storm and sidearm — 29 November 2026

[Implementation/evidence](OATH_STORM_AND_SIDEARM.md) adds an original rigid sidearm (4,916 triangles, one mesh/four material surfaces), an original synthesized shot, airborne lightning return and a suspended channel. Blender MCP connection again failed at localhost:9876. Blender 4.2.3 LTS ran locally, preserving `.blend` source in ignored `art_sources/oath_sidearm/` and exporting the active runtime GLB. No third-party upload, Tripo call or replacement character promotion occurred. Actual Godot GL images/movie and 30/60/120 Hz checks are separate from pending named physical-device performance and production-art acceptance.

## Two-boss reference revision — 29 November 2026

[Implementation report](BOSS_REFERENCE_IMPLEMENTATION.md) and [GL evidence](boss_pressure_evidence/index.html) cover Dusk Father and Last Oath only. Blender MCP was exposed but the local server at 127.0.0.1:9876 did not respond. Installed Blender 4.2.3 LTS ran locally in background mode to author 13 editable control actions, saved in ignored `art_sources/boss_reference/boss_reference_controls.blend` and exported to runtime AnimationLibrary controls. Existing approved models, skeletons and IK adapters remain; no mesh was promoted, third-party animation extracted, upload performed or Tripo operation invoked. Source/video hashes and exact baseline differences are recorded in the evidence manifest. The root `3d_automation.md` is the available guide; the referenced `docs/3d_automation.md` remains absent. Normal-speed offline movies are not Android benchmarks. Physical-device and production-art acceptance remain pending.

## Combat animation/VFX pass — 29 November 2026

Actual Blender MCP status, scene inspection, code execution, deformation renders and source reload were verified against Blender 4.2.3 LTS in a disposable loopback worker. The existing CC0 65-bone review body received 13 original editable control Actions plus 13 baked review Actions. The staged GLB exports only the 13 bone bakes; the runtime consumes a Godot control library through existing adapters. No cloud operation, asset upload or Tripo credit use occurred. A native Blender crash during Action-library reload preserved the saved source; the exporter was corrected to reopen the whole task-owned source and rerun successfully.

[Combat report](COMBAT_POLISH_UPDATE.md), [actual Godot comparisons](combat_polish_evidence/index.html), source hashes and Android resource-export evidence cover this pass. Physical Android frame-time, memory and thermal testing remain pending. This work does not promote or alter the staged Bridge Guardian pilot.

The task-owned Blender worker is stopped after source verification; the saved source and exports remain available. The receipt records the connection during this pass, not a permanently running background service.

## Environment pass — 28 November 2026

The workflow now also produces the five arena layouts and a Twin Beasts hunt-ground variant. [Map report](MAPS_UPDATE.md) and [actual Godot evidence](maps_revision_evidence/index.html) cover the review candidates. Twenty-four GLBs provide separate geometry presets, with shared 512/1024px mipmapped PBR textures; eight editable Blender files retain packed maps. Original local geometry and verified cached CC0 wood/rock were used, with no Tripo generation or uploads. Gameplay/collision regression passes; owner visual approval and Android measurements remain pending. The disposable worker was stopped after source finalization.

Large builds are split into one kit per MCP call to avoid the addon's 180-second reply timeout. The worker stop timer now survives opening task-owned Blender files; graceful shutdown after source finalization was verified. Historical character-pilot status below remains separate from this environment work.

Integrated 2026-11-27. Read [the guide](3d_automation.md), [boss manifest](BOSS_ASSET_MANIFEST.md), [pilot QA](BOSS_VISUAL_QA.md) and [review gallery](3d_automation_evidence/index.html).

## Installed and checked

| Component | Result |
|---|---|
| Blender | 4.2.3 LTS, existing installation retained |
| Blender MCP | 2.3.3 addon installed; Codex stdio registration added; real initialize/list-tools/get-scene-info calls passed |
| Blender worker | Disposable factory scene on **127.0.0.1:9876**; private working files were not opened |
| Tripo CLI/MCP | 0.11.4 installed and registered; MCP handshake/list-tools passed; balance reports authentication required |
| Tripo usage | **No generation, rigging, uploads or credit-consuming tasks submitted** |
| Tool policy | Prompt approvals; Blender cloud-generation tools disabled; Tripo registration restricted to read-only tools |
| Godot | Existing 4.7.2 / GL Compatibility retained |
| Source audit | 27 GLBs inventoried with hashes, metadata, geometry, rigs, clips, textures, roles and restrictions |
| Backups | Branch `automation/3d-pipeline-20261127-160625`; pre-change source ZIP and tracked patch under `builds/automation_backups/20261127-160625/` |

The current chat catalog does not hot-load these registrations. **Restart Codex to expose the tools in its next session.** Direct protocol probes verified them during this task. Tripo is optional for this pilot; its account has not been signed in. Run `tripo login` locally when needed; never send API keys in chat. Signing in does not authorize generation or uploads.

## Local workflow

Commands and pinned toolchain: [tools/asset_pipeline/README.md](../tools/asset_pipeline/README.md). Start/stop the disposable worker with `Start-3D-Automation.ps1` / `Stop-3D-Automation.ps1`. A separate interactive Blender can use the installed addon after stopping the disposable listener and enabling Interface: MCP for Blender in Preferences.

- Editable sources: `art_sources/blender_work/bridge_guardian/guardian_imported_original.blend` and `guardian_low_review.blend`.
- Untouched copy: `art_sources/imported_originals/bridge_guardian/bridge_guardian_low.glb`.
- Blender-exported candidate: `asset_staging/bridge_guardian/bridge_guardian_low.glb`.
- Imported test copy: `scenes/visual_tests/generated/bridge_guardian_low.glb`.
- Test scene/adapter: `scenes/visual_tests/BridgeGuardianPilot.tscn`; it reuses the live retarget/IK adapter through a small model-factory override.
- Evidence: `docs/3d_automation_evidence/`, including Blender views, wireframe, stress pose, Godot views and `guardian.mp4`.

The live registry still loads its original approved resources. No candidate is promoted. The sole live adapter change is an overridable model factory with the same existing default path; combat, progression, save schema and authority code are unchanged. All Android presets exclude staging, editable art and visual-test scenes; an actual Android resource-pack export passed the exclusion scan.

## Pilot facts

Female Warrior by Chenchanchong; publisher API refreshed and saved locally with its CC BY 4.0 listing. Attribution and modification notice are included. This confirms the publisher's license claim, not blanket ownership of every third-party component.

| Measure | Supplied Low | Staged Blender export |
|---|---:|---:|
| Triangles | 21,976 | 20,690 |
| Material slots | 4 | 3 |
| Native joints | 76 | 76 |
| Maximum nonzero influences | 4 | 4 |
| Unweighted skinned vertices | 0 | 0 |
| GLB bytes | 4,139,704 | 3,836,392 |

Only the unused source weapon was removed. Body silhouette/weights and existing <=1024px PBR maps were preserved. This is a small pipeline cleanup, not a visual remodel or a claimed FPS improvement. The live adapter already hides that weapon, so visible runtime triangles/draw calls are not claimed to fall by the full file-level delta. Medium/High use the same Low mesh; no artificial High version was created.

## Pending gates

Technical Godot checks pass. Owner visual acceptance, per-component rights review and a named physical Android session are pending. No phone is connected. Fixed-frame Godot capture on Intel Iris Xe / i5-1235U. Not a phone or real-time FPS benchmark. The approximately 59-second video includes 30 seconds of idle stability, locomotion/turns, guard contacts, all Guardian move IDs, spear presentation, counters and finisher/heart-phase poses.

The audit keeps the noncommercial Mortal Blade sources and Twin Beasts 1 embedded animations quarantined for new integration. Black Wolf stays excluded after the owner's device result. Last Oath and Memory of the Father receive no automatic substitutions.


Observed visual limitation: the grip close-up shows fingers extending away from the polearm rather than wrapping naturally around it. The numerical palm/joint alignment check does not certify finger articulation. Keep this pilot staged until that polish and owner/device review pass.


The disposable Blender worker is running on loopback after a verified stop/start cycle. Use the README commands with a process-scoped PowerShell execution-policy override; the machine-wide execution policy was not changed. The existing live Wolf 1 GLB was also inspected: it contains zero embedded source animation clips.
## Combat reference update — 29 November 2026

The owner's four gameplay videos in `docs/Video References` were inspected for the defense stance, One Mind draw, Mortal Draw and Dusk Father Dragon Flash. [Implementation and evidence](REFERENCE_COMBAT_UPDATE.md). Existing live models/rigs were retained; no new pilot mesh was promoted.

Blender MCP tools were exposed in this session, but the addon status query could not connect to localhost:9876. This task used existing Godot pose/retargeting controls and original procedural effects; it did not create a Blender source/export or call Tripo. Original reference videos and restricted sources were preserved. The guide at `docs/3d_automation.md` was absent; the existing root `3d_automation.md` was read. Physical Android validation remains pending.
# Cinematic menu pose — 4 December 2026

For this separate menu-only pass, Blender MCP was initially disconnected. The disposable project worker was started on loopback; `get_addon_status` then confirmed Blender 4.2.3 LTS, matching protocol, telemetry off and all cloud integrations off. MCP inspected the 65-bone CC0 body and 96-bone native Samurai, authored the eight-second control loop, baked editable review sources, exported a staged review GLB and inspected multiple angles. No original downloads were overwritten, no cloud generation/upload occurred, and no boss art was promoted. [Implementation, source files and actual Godot evidence](../MENU_CINEMATIC_POSE.md). Phone validation remains pending. The existing root `3d_automation.md` was used because the `docs/` copy remains absent.
