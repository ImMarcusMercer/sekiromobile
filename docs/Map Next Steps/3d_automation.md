# 3D Automation Pipeline — Sekiro-Mobile

**Workflow:** Codex + MCP for Blender + Tripo CLI/MCP + Blender + Godot 4  
**Document version:** 1.0 — 2026-11-27  
**Status:** Setup/integration instructions, **not** a claim that the MCPs, assets, or game were installed or modified.  
**Scope:** Character and boss models, weapons, rigging, animation, materials, Low/Medium/High asset variants, and Godot integration.  
**Primary target:** Godot 4.x, GDScript, GL Compatibility, low-to-mid-range Android devices.

> **Principle:** Codex orchestrates; Tripo optionally generates new geometry/textures; Blender MCP edits, validates, optimizes and exports; Godot imports and runs the result. **Gameplay timing, damage, posture, hitboxes, saves and boss AI remain owned by the existing game, not by graphics assets.** A model that imports is not necessarily a rigged, animated or production-quality game asset.

## 0. Critical rules before starting

1. **Back up or branch the existing Godot repository.** Stage all third-party assets outside live `assets/` until approved. Never overwrite the user's original GLB/FBX/BLEND files.
2. **Use the already-downloaded, approved boss models first.** Tripo is for missing original geometry (accessories, armor, weapons, props) or genuinely unusable candidates; do not regenerate a good licensed asset by default.
3. **No paid API actions without explicit permission.** Tripo account sign-in and MCP installation may be free, but generation, rigging, texturing and conversion can consume credits. Codex must show the proposed task, estimated charge (if provided by the service), and obtain authorization **before** initiating it.
4. **Do not upload copyrighted or third-party asset files to Tripo without checking redistribution, processing and service-upload permissions.** A CC BY download does not automatically authorize every external use. Keep restricted sources local; never upload a model containing another game's proprietary geometry/animation.
5. **License gate:** The previously identified *Mortal Blade* model has an embedded **CC BY-NC 4.0** license; quarantine it and do not include it in any commercial/releasable package. **Twin Beasts 1 animations** need verified provenance before integration. Record source URL, author, license version, attribution and modification history. Check each asset individually. Tripo Studio **Free-plan generated outputs are reported by Tripo as noncommercial**; confirm the exact applicable terms for the chosen CLI/API account and output before release.
6. **No silent gameplay changes:** Preserve the 180 ms deflect window, existing combat/startup/contact events, damage/posture rules, 3-heart logic, boss phases, stage order, practice item economy and network-authority boundaries.
7. **Do not equate a 1K-texture GLB with low-poly geometry.** Low/High must be measured separately for triangles, materials, draw calls, texture memory and frame time.
8. **Avoid false completion claims.** Blender render / offline MovieWriter at 60 FPS is not real-time Android performance. Report test environment and which validations were actually run.
9. **Keep services local and scoped.** Blender MCP can execute Python inside Blender. Do not expose its server publicly, load untrusted code into Blender, or give Codex unrestricted access to private files. Back up before automation and use tool approval prompts.

## 1. Architecture and responsibilities

```text
Human selection and approval
          |
          v
Codex — planning, repo inspection, task orchestration, reports
      |                                 |
      | MCP: Tripo (optional)           | MCP: Blender
      v                                 v
Tripo generation/texture/rig       Blender desktop + addon
      |                                 ^
      |    Downloaded/generated GLB      |
      +-------->  staging/inbox --------+
                                        |
                            inspect / fix / retarget
                                        |
                         source .blend + optimized GLBs
                                        |
                             Godot 4 import adapter
                                        |
                           test scene / combat QA
                                        |
                     Android Low / Medium / High testing
                                        |
                           approved runtime assets
```

**Codex** must inspect repository files, maintain the asset manifest, invoke tool actions only where supported, and run test scripts. **Blender MCP** is for scene/model manipulation and visual verification, not a substitute for sculpting expertise. **Tripo MCP** is for optional generated 3D assets; it does not itself guarantee clean topology, compatible rigs, precise combat animation or suitability for phones. **Godot** stays the source of truth for actual game behavior and runtime acceptance.

Do **not** connect the two MCP servers to each other. Connect **both independently to Codex**; Codex passes local files and instructions between the steps. Blender MCP may have its own optional Tripo integration, but avoid enabling two credit-consuming generation routes by accident.

## 2. Prerequisites (Windows/PowerShell)

- Windows development machine with the current Sekiro-Mobile repository, a working Git installation, and sufficient disk space for source models/textures.
- **Codex CLI or desktop app** with access to a local machine and local MCP servers. Hosted/cloud Codex sessions may not have access to the Windows Blender process; perform this workflow in a compatible local Codex environment.
- **Blender** installed and able to launch normally.
- **Godot 4.x** installed. Preserve the engine version used by the project's current test/build configuration; do not upgrade automatically.
- **Node.js 20+** and `npx` (for Tripo MCP).
- **Astral `uv` / `uvx`** (for Blender MCP).
- A **Tripo developer account**, authorized through the CLI. Verify available credits and applicable output-use terms before generation.
- Use an ordinary Windows terminal; keep API credentials out of Git, screenshots and chat logs.

Check tools:

```powershell
codex --version
blender --version
node --version
npx --version
uvx --version
godot --version
```

If a program is not on `PATH`, use its full local path or configure PATH before continuing. Install `uv` on Windows with:

```powershell
winget install --id=astral-sh.uv -e
```

Reopen PowerShell after installation. Download Blender and Godot only from their official sites.

## 3. Connect Blender MCP to Codex

**Official community server:** https://github.com/ahujasid/mcp-for-blender (a third-party tool, not produced by the Blender Foundation).

### Manual, inspectable setup (recommended)

In PowerShell:

```powershell
# Install the Blender addon; this does not connect to your game yet.
uvx mcp-for-blender install-addon

# Register the stdio server in Codex.
codex mcp add blender -- uvx mcp-for-blender

# Verify registration.
codex mcp list
```

In Blender, go to **Edit → Preferences → Add-ons**, enable **Interface: MCP for Blender** (if not enabled), then reopen Blender if required. In the 3D Viewport press **N**, select **MCP for Blender**, and click **Start MCP Server** if it is not already running. Restart Codex after registering servers.

**Alternative:** `uvx mcp-for-blender setup` automates client/addon configuration. Prefer reviewing the repository and manual instructions instead of executing third-party remote installation scripts blindly.

**Codex desktop app:** Settings → MCP servers → Add server → STDIO → name `blender` → command `uvx` → argument `mcp-for-blender` → Save/Restart (or use the CLI command above).

**Verification prompt to Codex:**

> Show your available Blender MCP tools. Inspect the current Blender scene without altering it; report the object names, count, Blender version and current file path. If the connection fails, stop and diagnose it. Do not execute Python or delete objects during this connectivity test.

If Codex lists the server but cannot see Blender, check the addon is enabled, the Blender-side server is running, and no second client is already using the same service. On Windows, if Codex cannot find `uvx`, use the full executable path and restart the client.

### Optional `config.toml` alternative

In `~/.codex/config.toml` (typically `%USERPROFILE%\.codex\config.toml`):

```toml
[mcp_servers.blender]
command = "uvx"
args = ["mcp-for-blender"]
startup_timeout_sec = 30
tool_timeout_sec = 180
default_tools_approval_mode = "prompt"
```

**Do not configure both CLI and TOML twice as separate `blender` servers.** The CLI command already writes to Codex configuration. Tool-approval behavior can be adjusted according to current Codex support. Verify the current setting with `codex mcp list` or Codex Settings.

## 4. Connect Tripo MCP to Codex

**Current official docs:**
- https://developers.tripo3d.com/en/mcp
- https://developers.tripo3d.com/en/docs/cli
- https://developers.tripo3d.com/en/pricing

### Install and authenticate

Tripo documents a Node.js 20+ CLI and an MCP entry point. Run an interactive CLI login in your own PowerShell session:

```powershell
npm install -g tripo-cli
tripo login
tripo doctor
tripo balance
```

`tripo login` uses a browser/device-code authentication flow. If the installed CLI supports a different login syntax, follow the output from `tripo --help` or the official documentation rather than guessing credentials. **Never paste API keys into prompts or commit them.** International and mainland-China account regions may differ; use the region of the account you actually created.

**Register the MCP server:**

```powershell
codex mcp add tripo -- npx -y tripo-cli mcp
codex mcp list
```

Tripo also advertises a remote MCP endpoint (`https://developers.tripo3d.com/mcp`); use the local stdio option above for this workflow because it keeps local asset paths and approval steps straightforward. Codex may need restarting after server registration.

**Verification prompt to Codex:**

> Identify the installed Tripo MCP tools. Verify account authentication and show available credits/usage information *without generating a model*. Do not start any chargeable request. Report which of text-to-3D, image-to-3D, texture, rig, animate, decimate and convert operations are actually supported by this installed toolset.

**Important cost distinction:** Tripo Studio subscriptions, free credits and developer/API usage may have different entitlements. Check the **specific** account, API balance and task price. Even successful experimental tasks may consume credits. Request explicit approval for each batch, not merely a blanket instruction to “use Tripo.”

### Optional manual Codex config (instead of CLI registration)

```toml
[mcp_servers.tripo]
command = "npx"
args = ["-y", "tripo-cli", "mcp"]
startup_timeout_sec = 45
tool_timeout_sec = 240
default_tools_approval_mode = "prompt"
```

Use this only if you did not already register the same server using `codex mcp add`.

## 5. Safe project directory layout

**Do not relocate existing project files blindly.** Adapt paths to the inspected repository. The structure below separates downloads, editable sources, approved runtime models and test evidence.

```text
Sekiro-Mobile/
├── art_sources/                 # editable .blend, original imports; exclude from APK
│   ├── imported_originals/     # untouched downloads, source/license records
│   └── blender_work/           # working .blend scenes and backups
├── asset_staging/              # non-production, gitignored
│   ├── incoming/               # GLB/FBX/ZIP provided by owner
│   ├── tripo_generated/        # only user-approved generated results
│   ├── inspections/            # mesh/rig/material reports
│   └── previews/               # renders/turntables for approval
├── assets/
│   └── bosses/
│       └── <boss_id>/
│           ├── low/<boss_id>.glb
│           ├── high/<boss_id>.glb
│           ├── materials/
│           └── license.md
├── scenes/
│   └── visual_tests/
├── scripts/
│   ├── graphics_quality.gd    # reuse existing if present
│   └── ...
├── tests/
│   └── ...
└── docs/
    ├── 3d_automation.md
    ├── BOSS_ASSET_MANIFEST.md
    ├── ASSET_LICENSES.md
    ├── ANIMATION_INTEGRATION.md
    └── BOSS_VISUAL_QA.md
```

Keep `art_sources/` and `asset_staging/` excluded from Android export; whether they belong in Git/LFS depends on repo policy and third-party redistribution rights. Never remove the existing `CORE.md`, `CREATION.md`, `NETWORKING.md`, `BOSS_MOVESETS_FILLED.md` or `ISSHIN.md`.

### Existing game integration points to inspect

Your latest documented project state mentions `scripts/base_character_visual.gd`, `scripts/boss_wardrobe.gd`, `scripts/fighter_animations.gd`, `scripts/enemy_appearance.gd`, `scripts/graphics_quality.gd`, `scripts/boss_move_catalog.gd`, `scripts/boss_move_sequence.gd` and `scripts/arena_builder.gd`. **Check that these files and their current APIs really exist before modifying them.** Avoid introducing duplicate graphics managers or animation authorities.

## 6. Asset intake and compliance gate

Codex should produce a row for **each source asset** before edits begin:

| Required field | Example / expected evidence |
|---|---|
| Internal ID and assigned boss | `bridge_guardian / female_warrior` |
| Creator, exact source URL, download date | Actual model page |
| License and any embedded third-party restrictions | Exact license text and attribution requirements |
| Original file hashes | SHA-256 for untouched imports |
| Original formats and file sizes | GLB/FBX/BLEND |
| Mesh triangle/vertex counts | Blender inspection, not estimates from file size |
| Meshes, materials, draw-call implications | Actual model report |
| Skeleton/skin | Armature, bone names/count and valid skin weights |
| Animation inventory | Clip names and source/provenance |
| Textures and format | Pixel dimensions, channels, estimated memory |
| Scale, orientation, origin | Physical-size convention for Godot |
| Known blockers | Rigging, license, texture, performance |
| Status | `staged`, `blocked`, `QA`, `approved`, `integrated` |

For sources with unknown terms, **do not infer a permissive license simply because the file can be downloaded**. If the user's chosen model contains CC BY-NC parts, unlicensed kitbashes, or ripped content, quarantine the affected components until rights are clear. Only the owner can approve replacements and external uploads.

## 7. One-asset pipeline (execute in this order)

### A. Audit and select

1. Inventory every downloaded boss file and map to the selected roster.
2. Record real mesh/material/texture/skeleton/animation statistics.
3. Verify licenses and restrict any questionable sources.
4. Choose a small pilot: **Bridge Guardian, Low only**. This was identified as the most manageable humanoid test candidate. Do not begin with Last Oath or a dragon as the first rigging experiment.
5. Ask for approval of any proposed Tripo generation. Prefer **editing existing licensed content locally**.

### B. Import to Blender

1. Use the Blender MCP tool to load the **staged copy** of the candidate, not the original file in place.
2. Save an editable working `.blend` immediately; record source file hash and Blender version.
3. Check rest pose, scale, coordinate axes, armature object, bones, UVs and PBR textures.
4. Render front/back/side/three-quarter and wireframe views. Capture full-body, hands, feet, weapon grip and critical deformations.
5. Flag material mismatches, flipped normals, missing textures, inconsistent transforms and scale errors.

### C. Improve or generate missing pieces

Use Blender MCP to inspect and adjust geometry, materials and rig behavior. Use Tripo *only when a distinct required mesh is absent* (for example, an original spear head, helmet accessory, rooftop prop or decorative armor), and only after approval and license/billing checks.

For Tripo requests, specify original design, one isolated object, neutral pose if appropriate, intended target length/scale, PBR texture request, and no franchise-specific likeness. Export to staging, inspect geometry and license before merging. Do **not** assume auto-rigging or generated animation meets combat quality. When generated output has unacceptable topology, fused surfaces, unusable hands or deformations, reject it rather than masking flaws with materials.

**Example Tripo generation request (only after owner approval):**

> Generate one original feudal-fantasy spear suitable for a high-mobility polearm boss: ash-wood shaft, darkened steel leaf-shaped head, restrained brass fittings, no character or background. Separate materials for steel/wood/leather, physically coherent dimensions, game-editable mesh, glTF/GLB output. This is an original Sekiro-Mobile asset, not a replica of an existing game's weapon. Produce into staging for review only.

### D. Create a real Low/High pipeline

1. Archive high-detail original and editable Blender scene.
2. Create **high** as the best optimized game-runtime mesh, not automatically the maximum-resolution source.
3. Create **low** with actual geometry reductions (manual LOD/retopology or carefully validated decimation), lower material count and appropriate texture sizes.
4. Bake normal/AO/detail maps from high-poly source to runtime meshes when useful.
5. Preserve recognizable silhouette and deformation at shoulders, elbows, knees, fingers, weapon grips and face.
6. Verify skin weights, UVs, normals, tangent space, transparency and the armature after each mesh simplification.
7. Export each approved variant as `.glb`. Use consistent roots, local scale, orientation, bone mapping and named weapon sockets.
8. Produce a **delta table** of triangles, materials, texture dimensions, estimated texture bytes, .glb size and test draw calls.

**Planning targets, not device guarantees:**

| Property | Low starting target | High starting target |
|---|---|---|
| Humanoid boss triangles | ~10k–35k | ~30k–70k, profile exceptions |
| Character textures | 512–1024px | 1024–2048px |
| Materials | Minimize material slots | Moderate and justified |
| Bone influences | Prefer ≤4 per vertex for Compatibility | Verify Compatibility behavior |
| Animation clips | Same logic and contact metadata | Same logic and contact metadata |
| Combat collider/hitbox | Gameplay-owned shared definition | Exactly the same definition |

Large creatures and dragons need **separate** budgets derived from their on-screen size, skeleton complexity and device testing. A 341k-triangle RONIN is not automatically suitable even for High.

### E. Animation and rigging

1. Check whether source model has a valid skeleton/skin. If not, label as **unrigged**, not animation-ready.
2. Retarget compatible clips using bone maps/rest-pose corrections; **do not simply copy animation tracks to mismatched bone names**.
3. Use Blender for limited corrective weight painting, glove/weapon attachment, root motion cleanup and the necessary keyframing. If automated tools cannot produce acceptable bending or cloth behavior, document a blocker honestly.
4. Test locomotion, turning, guard, light/heavy attacks, deflect, hit/stagger, posture break, deathblow and phase-specific moves appropriate to the boss.
5. Never substitute a generic sword swing for a distinct `ISSHIN.md` contact event and call it complete.
6. Preserve exactly one damage source; animation events express the visual moment and cue the existing authority/hit geometry, not independent damage.
7. Record animation event alignment (startup, active contact, recovery, cancel/branch, foot plant and weapon reach) against source combat definitions.
8. Make normal-speed gameplay video; use single-frame/slow-motion review only as additional evidence.

### F. Godot import and visual adapter

1. Export the `.glb` files to a **test area** of the Godot project first.
2. Let Godot import them and inspect `Skeleton3D`, `AnimationPlayer`/`AnimationTree`, materials and node transforms. Check the GL Compatibility renderer, not merely desktop Forward+.
3. Build or reuse a **boss visual adapter** that changes only visual child meshes/skeleton presentation, preserving parent `CharacterBody3D`, collision objects, AI, attack IDs and authority.
4. Bind visible sword/hammer/spear/bow geometry to appropriate bone sockets, with explicit offsets and equip states. Adjust grip IK or poses as necessary.
5. Do **not** bake combat hitboxes into model meshes. The existing combat system controls attack collision, posture/HP and deflection.
6. Test both graphics qualities for identical position, orientation, collision, attack timing and range.
7. Keep fallback visuals if an import/rig fails. Never crash a campaign stage because a High asset is missing.
8. Promote into live boss scenes **only after** visual, animation, combat and license gates pass.

### G. Android acceptance

1. Run a desktop GL Compatibility regression first.
2. Export an up-to-date Android build and test on **named physical low-/mid-range phones**.
3. Collect average FPS, 1% low/frametime distribution, memory, sustained thermals, loading time and visual readability during real combat.
4. Compare Low/Medium/High on the **same device, same scene, same camera and same combat script**.
5. Reject effects or meshes that degrade deflect readability, increase frame spikes or clip the camera, even if screenshots look better.

## 8. Approved boss-role mapping

| Encounter | Approved selected foundation | Special rules / blockers |
|---|---|---|
| Gate Warden | Low-poly Orc **and** Giant Warrior | Separate appearance variants, not automatically graphics variants or phases; each independently gets Low/High if viable |
| Storm Heir | Shadowflame Samurai | Retarget and adapt fire-themed elements to approved storm/wind role |
| Hall of Echoes | Monk | Ensure real keeper/decoy distinction, no unapproved damaging clone |
| Marsh Colossus | TROLL | Large-body collision, non-humanoid motion; giant hammer is a separate weapon task requiring choreography review |
| Mist Sentinel | Warrior Monk | **Material compatibility test required before integrating** |
| Dusk Father | RONIN | Existing heavy polygon cost; validate adaptive movements and licensed components |
| Bridge Guardian | Female Warrior | **LOW ONLY; first pilot;** High setting falls back to same approved Low version |
| Sky Dragon | Chinese Dragon | Do not replace humanoid combat proxy with creature rig until movement, contact, collision and camera contract passes |
| The Last Oath | Model from `https://skfb.ly/oxvtT` | **Rigging and skinning blocked/unverified**; preserve `ISSHIN.md`; CC BY-NC *Mortal Blade* asset is quarantined |
| Veil Dancer | Anime Dancer | Validate original license, aerial action, feet/hand deformation |
| Twin Beasts | `https://skfb.ly/pJVLL` and `https://skfb.ly/pLV7S` | Two separate creatures **sequentially**; Beast 1 animation provenance unresolved |
| Memory of the Father | **Not yet approved** | Do not silently substitute Dusk Father's model; reuse may be proposed for user approval |
| Ash Demon | Lava Monster | Heavy mesh and particle-cost optimization; validate creature rig |

Do not mark a boss integrated just because a base mesh has been staged. Gate Warden models are *different appearances*; any Low/High splits happen inside each appearance. Respect Bridge Guardian's Low-only selection.

## 9. Runtime graphics setting contract

Use the **existing** graphics preference manager (reportedly `scripts/graphics_quality.gd`) unless the current project disproves that structure. Expose Low, Medium and High without requiring all three physical mesh variants.

- **Low:** Low mesh + low textures + reduced shadows/particles.
- **Medium:** Low or High mesh based on measured load + medium material/texture settings, with identical combat behavior.
- **High:** Optimized High mesh when approved; otherwise safe Low fallback. Never demand a non-existent High variant (Bridge Guardian).
- Defer visual swaps during attack, deathblow, stagger, phase transition or while skeleton tracks are bound; apply in menu, new scene, or a safe idle transition.
- Persist preference with existing game settings. Quality changes must not alter hitbox geometry, heart resets, AI decisions, damage, attack cadence or deflect windows.

**Configuration pseudo-data (NOT a drop-in GDScript API):**

```json
{
  "boss_id": "bridge_guardian",
  "visuals": {
    "low": "res://assets/bosses/bridge_guardian/low/bridge_guardian.glb",
    "medium": "use_low",
    "high": "use_low"
  },
  "combat_profile": "unchanged",
  "license_verified": false,
  "rig_verified": false,
  "godot_import_verified": false,
  "android_verified": false
}
```

Only switch `*_verified` fields to true when evidence exists. Do not copy this JSON directly into existing production config without adapting to current project APIs.

## 10. Codex agent instructions (`AGENTS.md`-ready excerpt)

If the repository already has an `AGENTS.md`, merge this block carefully rather than replacing existing instructions.

```markdown
### 3D ART AUTOMATION: REQUIRED BEHAVIOR
- Use `docs/3d_automation.md` as the pipeline guide; treat it as procedures, not proof that services are connected.
- First enumerate MCP tools and inspect the current Godot repository and asset intake directories.
- Never trigger Tripo billable operations or upload third-party models without explicit owner approval and license validation.
- Use Blender MCP for staged local editing, inspection and visual comparison; preserve original assets.
- Create editable `.blend` sources, verified GLB runtime exports, real mesh Low/High variations where approved, asset manifest and provenance records.
- Begin with Bridge Guardian Low-only; use it to prove imports, rigging, animation and combat compatibility.
- Keep gameplay states, damage, hitboxes, phases, timing, saves and online-authority contracts unchanged.
- Treat Mortal Blade (CC BY-NC) and unverified Twin Beasts 1 animations as quarantine items.
- Render neutral, textured and in-engine views. Do not call generated concept art or offline 60-FPS video proof of production readiness.
- Never propagate failed/rejected assets. Report blockers with evidence; maintain reversible changes and test after each promotion.
```

### Initial Codex task (copy/paste)

> Inspect `docs/3d_automation.md` and the current repository. Check both Blender and Tripo MCP connections **without changing assets or consuming credits**. Inventory the supplied boss downloads and generate `docs/BOSS_ASSET_MANIFEST.md` with real file names, source/licensing notes, mesh stats, skeletons, animations, materials and blockers. Build an **isolated Bridge Guardian Low-only** import/animation test using its approved Female Warrior model, preserving combat hitboxes, AI and phase logic. Do not promote anything into the campaign. Produce front/back/side images, wireframe, rig deformation test, a normal-speed Godot recording and a test report. Ask approval before any Tripo generation or production promotion. If tools or files are missing, show exact blockers rather than fabricating completion.

### Optional Tripo task (submit for separate approval)

> Propose **one** original missing asset that cannot be satisfactorily built from licensed local sources. Specify why, anticipated usage credits and license status. Do not generate or upload anything yet. After explicit approval, generate into `asset_staging/tripo_generated/`, inspect in Blender, optimize and present a comparison. Only the user may approve integration.

## 11. Quality gates and definition of done

| Gate | Must demonstrate | Failure behavior |
|---|---|---|
| 0 — rights | Exact license, source, attribution, acceptable downstream use | Quarantine |
| 1 — geometry | Mesh/triangle/material reports; correct form and proportion | Reject or repair in staging |
| 2 — rig | Skeleton, weights, rest pose and deformation | Mark unrigged/blocked |
| 3 — animation | Usable locomotion, reactions, attack poses, blend and contact alignment | Keep gameplay proxy |
| 4 — Godot | GL Compatibility import, no missing resources, correct scale and sockets | Do not promote |
| 5 — combat | AI, timing, attacks, deflect, posture, hearts and results unaffected | Revert and debug |
| 6 — visuals | Actual in-engine screenshots and gameplay, not external renders only | Continue iteration |
| 7 — graphics | Low and High genuinely differentiated if promised; fallback verified | Fix registry |
| 8 — Android | Real named-phone framerate/memory/thermal tests | Device status pending |

**Only after all applicable gates pass** may an asset be marked `integrated_and_verified`. Keep separate labels `staged`, `technical_test`, `art_rejected`, `blocked`, `integrated_unverified`, and `integrated_and_verified`.

**Minimum test sequences for a humanoid boss:** idle (30 s); walk/strafe/run/stop; full-body turns; guard and 10 consecutive player strikes; normal block and perfect deflect; every active move ID at least once; thrust/sweep counter; posture break/deathblow; final-heart phase transition; graphics quality switch at safe time; quit/restart save smoke; one representative Android session.

**Per-test evidence:** test date, engine/Blender versions, commit/hash, model and variant, device name if physical, exact commands/actions, pass/fail, screenshots or full-speed video path, and known issues. No test result should be inferred from a folder name or generated filename.

## 12. Troubleshooting

| Symptom | Check / action |
|---|---|
| Codex says Blender MCP missing | `codex mcp list`; CLI vs desktop Codex host, process restart, `uvx` on PATH |
| Blender disconnected | Addon enabled; `N` → MCP for Blender → server running; only one client using addon; local network/firewall not blocking loopback |
| `uvx mcp-for-blender` fails | Check `uvx --version`, terminal restart, latest official README and package name (`mcp-for-blender`, not old `blender-mcp`) |
| Tripo cannot authenticate | `tripo login`, `tripo doctor`; correct regional account; no API key in shared files; verify local Node 20+ |
| Tripo tools available but generation fails | Account credits, toolset support, rate limits, login region; **do not automatically retry a billable task** |
| Imported GLB has no animations | Check source asset; retarget/import separately; do not claim the model is animation-ready |
| T-pose/strange bone rotations | Compare rest pose, bone mapping, skeleton orientation, root transforms, import retarget settings |
| Clothing explodes on movement | Broken weights, armature modifiers, scale, skinning influence limits, retarget mismatch |
| Materials differ in Godot | glTF PBR support, alpha mode, roughness/metallic maps, normals/tangents, Compatibility lighting limitations |
| Low and High render equally costly | Texture-only difference; inspect actual triangles, materials, draw calls and GPU memory |
| Combat hit timing shifts | Wrong visual event synchronization; revert visual changes, keep authoritative combat timer unchanged |
| Model appears much too large | Unit scale, Blender applied transforms, root hierarchy and Godot import scene transform |
| Dragon or beast animates as humanoid | Wrong rig adapter; use creature-specific skeleton/animation/controller and a separate combat test |
| Offline render says 60 FPS | Fixed MovieWriter output rate is **not** real-time performance. Benchmark on physical devices |

## 13. Reporting format (every milestone)

```text
Asset / assigned boss:
Source URL / author / verified license:
Original hash / source format:
Blender + Godot versions:
Low triangles, materials, textures, .glb size:
High triangles, materials, textures, .glb size:
Skeleton / retarget status:
Animation clips and tested move IDs:
Godot import / visual test:
Actual desktop render tests:
Actual Android device / FPS, frame times, memory, thermals:
Before/after image and video paths:
License or billing concerns:
Pass/fail gates / blockers:
Decision: staged / rejected / needs approval / approved / integrated
```

## 14. References and current setup sources

Checked 2026-11-27. If CLI commands or terms change, the **current official documentation takes precedence**:

- MCP for Blender (community integration): https://github.com/ahujasid/mcp-for-blender
- Tripo MCP: https://developers.tripo3d.com/en/mcp
- Tripo CLI: https://developers.tripo3d.com/en/docs/cli
- Tripo API pricing / credits: https://developers.tripo3d.com/en/pricing
- Tripo Studio product-use guidance: https://www.tripo3d.ai/help/privacy-policy/how-to-use-tripo-models-commercially
- Tripo Terms: https://www.tripo3d.ai/terms
- Codex MCP configuration: https://learn.chatgpt.com/docs/extend/mcp
- Godot supported 3D formats: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
- Godot import configuration: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html
- Godot skeleton retargeting: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html

---

**Next action:** Place this document in your Sekiro-Mobile repository as `docs/3d_automation.md`, then run the **Initial Codex task** in §10. No existing model, animation or game scene has been integrated by creation of this document alone.
