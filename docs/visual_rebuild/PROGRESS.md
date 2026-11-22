# Visual rebuild status

**Live phone-test experiment — 2026-11-20:** the user's latest instruction
supersedes earlier technical promotion gates for this experiment. Thirteen
prepared appearances now run in their eleven assigned boss encounters. Four
automatic rigs, native-skin retargeting, separate Gate Warden variants and
sequential beasts are implemented, with no decimation. The known blocked Last
Oath replacement/Mortal Blade are excluded and supplied wolf clips were removed.
Existing combat authority remains. The art-quality milestone is still incomplete;
rough weights, materials and creature proxy/contact limitations are documented in
[current QA](../../BOSS_VISUAL_QA.md). See [current evidence](../boss_integration_runtime/index.html).
The entries below are historical pilot/research snapshots.

**Boss package implementation — 2026-11-20:** a playable isolated Bridge Guardian
study now retargets the supplied Female Warrior skin to existing combat clips,
with a visible original polearm and two-hand fitting. It completed an actual
unchanged-stat encounter in automated testing. Visual acceptance remains PARTIAL:
finger wrapping, cloth clearance, foot contacts and full combo review need work.
Mist has a static GL material test with conversion warnings. No pipeline was
propagated or campaign asset promoted. Last Oath's supplied Shogun is blocked by
explicit Fortnite provenance. See [boss QA](../../BOSS_VISUAL_QA.md) and
[evidence gallery](../boss_integration_v2/index.html). The broader art milestone
and Android acceptance remain incomplete.

**2026-11-20 selection update:** the user has explicitly approved the supplied
`samurai.glb` as the official default player. This is a different asset from the
rejected Iron Reed/regalia candidates and the two Grab3D research characters.
Its runtime copy retains the body/skin data and 96-bone rig, with 1K textures and
ground and duplicate katana removed. Its supplied katana now follows the live
weapon mount; no separate sheath exists, so the current sheath remains. The
65-bone gameplay rig still controls combat;
hand/foot IK aligns the visible body to existing targets without moving the blade
away from its authoritative control path. Original remains a saved option.
111 pose samples and real move/hit/deflect/guard checks passed. The broader art,
Last Oath and rooftop milestones below remain incomplete; this selection is not
a claim that Android performance or the full visual benchmark has passed.

**Review rejected by the user.** See [revision gate and required production workflow](REVISION_GATE.md).
The new gate jointly covers the player, Last Oath and Ember Rooftop; it supersedes
the character-only environment hold described in this historical iteration below.

**The requested production-quality overhaul is not complete.** Phase A is recorded;
Phase B has inspectable character candidates, but neither character meets the hero
quality gate. Environment production is held at that gate as requested.

## Actual changes

- Reviewed all 39 supplied screenshots and retained a hash/dimension manifest and
  seven contact sheets. See [audit and production order](AUDIT.md).
- Corrected the player candidate's missing armholes, shoulder volume and skirt
  shaping. Regenerated male/female editable Blender and skinned GLB assets with
  the existing rig and baked textile maps. [Player review](PLAYER_CANDIDATE_REVIEW.md).
- Added an independent Last Oath regalia candidate, editable Blender source and
  GLB modules with cloth, overlapping armor lames, shoulder/hip protection and
  ceremonial metal details. It retains the existing body/head, weapons and rig.
- Added a nonpersistent **Review character art candidates (work in progress)**
  switch under **Dev Mode**. Select The Last Oath to test both candidates in actual
  combat. Turn the switch off for baseline art. Editor-only availability applies
  to both menu and runtime injection; exported builds do not activate this path.
- Added `tools/visual_rebuild_review.gd`: identical starting seed/camera, actual
  normal-physics boss behavior and real guard commands; baseline/candidate frame
  sequences with explicitly scoped desktop capture telemetry.

Normal campaign appearance, arena construction, combat timings, collision bodies,
damage, heart count, progression and package version are retained. Candidates
were not promoted to shipping art. Existing unrelated workspace edits remain.

## Verified evidence

- [Moving baseline/candidate comparison](comparison.html): actual eight-second
  normal-physics combat runs, packaged from 51 baseline / 65 candidate frames.
  Playback uses average capture intervals; it is not frame-exact animation timing.
- [Desktop capture telemetry](combat_review.json): includes PNG readback/encoding
  overhead. Observed capture medians were 165.3ms baseline and 125.9ms candidate;
  these are not normal-play frame times or proof of a candidate speed improvement.
  Last-frame draw calls were 495 / 350, not full-session draw-call averages.
- Last Oath: 48 baseline/candidate captures across four poses and six directions.
  See [boss inspection and remaining defects](OATH_REGALIA.md).
- Both player variants passed named-skin/normalized-weight/attachment assertions,
  nine poses and three rear captures, plus selected quarter/full-speed playback.
- Seven Oath/shared-gameplay suites passed, including all 54 stages. Menu smoke
  passed for baseline and candidate direct boss launches with unchanged 1,000 HP
  and three hearts. Godot editor import and Python source compilation passed.
- Static inventory: 16 imported assets, zero missing dependencies. This is asset
  integrity, not visual quality or phone memory approval.

## Quality decision

The player candidate still has coarse collar/sleeve shapes, skirt intersections,
unrefined face/hair and incomplete material work. The Last Oath candidate is a
modular construction study, not a finished original sculpt or tailored costume.
Additional armor geometry does not solve those fundamental quality defects.

The feasible production route is a focused character-art pass: sculpt the head,
hands and garment forms; construct proper sleeve caps, gussets, closures and
layered collars; retopologize around deformation; UV and bake skin, cloth, leather
and lacquer as complete sets; paint and correct weights in extreme combat poses.
Use the existing rig and authoritative contact metadata as delivery constraints.
A commissioned original character artist or licensed compatible production asset
can supply this finish; provenance must be recorded before integration. The
current procedural builders cannot certify that professional finish.

After BOTH characters pass close/gameplay-distance moving review, rebuild the
Ember Rooftop with an original architecture kit and authored materials, then
review motion/VFX, propagate to other arenas and perform device optimization.
None of those later milestones is declared complete by these character changes.

## Reproduce

```powershell
godot --path . --script tools/armor_review.gd -- --rebuild --motion
godot --path . --script tools/armor_review.gd -- --female --rebuild --motion
godot --path . --script tools/oath_regalia_review.gd
godot --path . --script tools/visual_rebuild_review.gd
python tools/package_visual_review.py
godot --headless --path . --script tests/menu_smoke.gd
powershell -NoProfile -ExecutionPolicy Bypass -File tools/test_oath.ps1
```

No Android target was connected. No 30/60 FPS device, thermal or memory claim is
made. PNG readback/encoding adds overhead to desktop capture telemetry; it is not
an isolated renderer benchmark. The original GL Compatibility renderer remains.
