# Local 3D automation

## Environment kits

The owner-authorized full-map pass is documented in [MAPS_UPDATE.md](../../docs/MAPS_UPDATE.md), with [actual engine evidence](../../docs/maps_revision_evidence/index.html). It retains existing combat/collision ownership and production Dev Mode rules.

Use the existing start command, then run the pinned uvx Python environment with `run_maps_blender.py` (one kit per MCP call). `--only=ravine_bridge` limits rebuilding; `--props` builds the chapter props; `--finish-sources` packs the current PBR maps/tints in the editable sources. `prepare_map_textures.py` creates the shared 512/1024 sets from cached verified CC0 originals and original procedural maps. Reuse the committed texture import settings for mipmaps and S3TC/ETC2 compression. Reimport Godot after changing exports.

The worker's persistent stop timer survives opening task-owned Blender files. The ordinary stop helper now shuts it down after source finalization; `run_maps_blender.py --shutdown` is an explicit MCP fallback restricted to marked disposable scenes. Never run the generator against an unmarked/private Blender scene. The prior character pilot below remains separate.

Guide: [docs/3d_automation.md](../../docs/3d_automation.md). Status/evidence: [3D_AUTOMATION_STATUS.md](../../docs/3D_AUTOMATION_STATUS.md). This pipeline stages a Low-only Bridge Guardian; it does not promote files into the campaign or alter combat.

Installed tools are pinned: Blender 4.2.3 LTS, MCP for Blender 2.3.3 and Tripo CLI 0.11.4. Godot remains 4.7.2. Both MCP registrations use absolute executables in the existing user Codex config, with prompt approval. The installed Tripo default toolset exposes make, task get/wait, balance and history; rig/texture/convert are CLI capabilities, not claimed as exposed default MCP tools. No generation or uploads are authorized by installation.

Codex's Tripo registration currently allows **read-only tools only**; `tripo_make` is filtered out until a separately authorized request. Blender's optional cloud-generation tools are disabled to avoid a second billing route. Direct CLI use still requires the same explicit cost/rights approval; no wrapper silently authorizes it.

Start or stop the **disposable** loopback Blender scene:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/asset_pipeline/Start-3D-Automation.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/asset_pipeline/Stop-3D-Automation.ps1
```

Restart Codex after registration to expose its MCP tools. The factory scene keeps private working files untouched; optional cloud integrations and telemetry are disabled. Stop it before starting another listener on port 9876. The addon is installed in the Blender user addons directory; for a separate interactive Blender session, enable Interface: MCP for Blender in Preferences after stopping the disposable service.

Read-only audit and probes:

```powershell
python tools/asset_pipeline/inspect_sources.py
$uvx = "$env:APPDATA/Python/Python314/Scripts/uvx.exe"
$env:PYTHONUTF8 = '1'
& $uvx --from mcp-for-blender==2.3.3 python tools/asset_pipeline/probe_mcp.py
```

The probe only initializes MCP, lists tools, inspects the Blender scene and requests Tripo balance. Authentication data is not persisted in its receipt. For optional Tripo, run `tripo login` yourself and complete browser sign-in, then `tripo balance`; never share API keys in chat. Account authentication does not authorize paid requests or third-party uploads. Get task-specific cost/rights approval before either.

Build the reviewed local pilot in the disposable Blender scene:

```powershell
& $uvx --from mcp-for-blender==2.3.3 python tools/asset_pipeline/run_blender_task.py
godot --headless --editor --path . --quit
godot --headless --path . --script res://tools/asset_pipeline/test_guardian_pilot.gd
```

The Blender task refuses to run outside a background worker or marked disposable scene. It copies the original, saves imported/editable review `.blend` files, removes the unused source weapon, preserves body geometry/weights/materials, renders neutral/wireframe/stress views, exports a genuine Blender GLB and copies it into the excluded visual-test area. Source animations are absent; existing 65-bone gameplay controls drive the native 76-bone skin through the production adapter's small model-factory override. No alternative damage resolver is introduced.

Graphical screenshots and normal-speed fixed-frame animation review:

```powershell
godot --path . --rendering-method gl_compatibility --script res://tools/asset_pipeline/test_guardian_pilot.gd --write-movie docs/3d_automation_evidence/guardian.avi --fixed-fps 60 -- --record
```

Encode the AVI using the installed `imageio_ffmpeg` binary or another local video encoder. Fixed-frame output is not a performance test. Use `--visual` without MovieWriter for screenshots only, or `--pose-only` for a short deformation comparison.

`asset_staging/` and editable sources are ignored by Git/Godot import; `scenes/visual_tests/generated/` is ignored by Git but deliberately imported for QA. Every Android preset excludes both staging and all visual-test scenes. Existing live resources remain untouched. Quarantines are references/metadata, never destructive moves of user originals. No automatic production-promotion command is provided.
