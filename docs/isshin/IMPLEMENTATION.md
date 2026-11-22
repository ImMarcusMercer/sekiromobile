# The Last Oath — ISSHIN.md implementation

Implemented for the existing Stage 54 boss and its original identity. The eight
named roots remain. The runtime catalog now contains 91 recipes: 77 unchanged
non-Oath recipes and 14 Oath timelines, replacing its eight sequential recipes.

**Runtime integration is implemented; the reference-image production-art bar and
Android performance certification are not claimed achieved.** The supplied images
are recorded as the [next graphics update target](../art_overhaul/NEXT_GRAPHICS_TARGET.md).
The existing original costume/body remain; this task adds an original polearm,
weapon/equipment integration and editable combat choreography.

## Audit and scope

- `CampaignCatalog.stage(54)` resolves `last_oath`, `oath`, **The Last Oath**.
- Existing base vitality/posture/hearts remain 1,000 / 800 / 3. No save schema,
  economy, rewards, Combat Focus, package version or campaign identity changed.
- `BossMovesets.phase()` and existing phase pools remain: final-heart entry is
  Phase 2. Below 35% final-heart vitality enables storm variations inside that
  phase; it adds neither a phase reset nor another heart/deathblow.
- Existing 180ms deflect input, 320ms Mikiri, 200ms sweep lock and three-second
  boss deathblow opportunity remain shared constants. Tests assert them.
- Existing 55/45 defense/attack allocation and 10% opening calculation remain.
  The original ten-choice special allocation remains; a branch uses one reserved
  choice, not a fresh slot for each strike. A stale/unavailable Oath plan waits
  or approaches rather than falling through to a mismatched generic weapon hit.
- Baseline catalog, sequence, effects and all-54-stage combat tests passed before
  edits. Nine initial script snapshots are retained under
  `art_source/isshin_before_implementation/`, excluded from Godot scanning by the
  existing `art_source/.gdignore`. Existing uncommitted project work was retained.

## Integrated repertoire

| Specification | Runtime implementation |
| --- | --- |
| S01 Oathkeeper's Exchange | Three sword beats plus deliberately delayed heavy overhead, independent strike serials and 650ms final recovery |
| S02 Silent Draw | Announced two-cut variant; sword/hilt state at the left hip, sheath mouth and hilt have separate hand targets |
| S03 Charged Silent Draw | One branch decision at 1.60s. Close: hilt then marked low sweep. Far: crossing draw/counter-cut with committed advance. Consumes one special reservation before the choice |
| S04 Vow-Piercer | Anatomical right step, point-forward warning and collision-tested lunge; existing Mikiri and sidestep remain |
| S05 Parry Retort | Conditional Vow-Piercer variation after recent player deflection; slash, short-range hilt pressure, 600ms thrust tell and advancing thrust |
| S06 Wind-Cleaving Oath | One overhead wind release at 1.25s; marked path, bounded projectile, shared projectile defenses |
| P00 Final-heart transition | 1.75s without damage. Sword lowers, hilt/sheath state changes, right hand reaches back, polearm equips by 0.80s before AI release |
| P01 Standard of Ruin | Visible polearm broad cut, rising cut and overhead smash at 0.85 / 1.38 / 1.86s; 790ms recovery |
| P02 Mixed pressure | Two sword contacts followed by three polearm contacts. Stowed polearm and sheathed sword remain visibly accounted for. No hidden optional thrust |
| P03 Fivefold Gale | Five discrete firing/recoil beats and projectiles at 0.82 / 0.99 / 1.16 / 1.33 / 1.50s. Separately reserved Pointed Oath variation adds a 600ms thrust cue and 2.18s contact |
| P04 Storm-Spear Verdict | Airborne lift, one marked lane contact at 1.80s; leaving the lane remains the stated counter |
| L01 Storm variation | Strict <35% final-heart vitality: changed lean/lift, brighter lane and charged steel, one contact at 1.85s, recovery through 2.75s |
| L02 Last Breath Reprise | Strict <35%, reserved once per final-heart lifetime even if interrupted. Sword 0.62s, polearm 1.35s, overhead 2.48s; hold 1.95–2.40s; recovery through 3.35s |
| Optional P05 / P06 | Retreating Cleave and Leaping Standard with collision/range/cooldown checks; healing and flank/posture context inform preference |

Optional S07/S08, P07/P08 and L03 remain pending. This implementation does not
claim all 24 reference patterns, add a gun, or introduce lightning-return input.
See the [canonical runtime table](../runtime_movesets.md) for all 14 recipe IDs.

## Authored timing adaptations

ISSHIN.md explicitly describes proposed authoring values, not extracted frame
data. The tighter sword intervals were adapted to the actual controller's
unchanged 260ms parry reaction and 30Hz held-input retry:

| Pattern | Implemented contact times | End |
| --- | --- | --- |
| Exchange | 0.54, 0.88, 1.22, 1.82s | 2.47s |
| Silent Draw | 0.82, 1.16s | 1.60s |
| Charged far draw | 2.80, 3.14s | 3.78s |
| Mixed Standard | 0.52, 0.86, 1.47, 1.99, 2.65s | 3.25s |

These 340ms fresh-deflect beats are tested by actual `begin_guard`, `end_guard`,
reaction timers and `receive_attack` at 30/60Hz. The test never enlarges the
deflect timer to make a combo pass. Five rapid projectiles retain their specified
170ms interval; each independently supports existing guard/deflect/evasion.

Retort's proposed short thrust tell was extended to 600ms (1.39s contact). The
charged close branch has contacts at 1.95 and 2.60s to retain a full readable sweep
warning, ending 3.25s. All timings are authored values verified against the
implemented simulation, not measurements of another game's footage.

## Architecture and hit ownership

`OathMoveData` supplies absolute starts/contacts, recovery, weapon state, range,
cooldown, branch and root movement. `BossMoveCatalog` merges only those Oath
definitions. `BossMoveSequence` owns an optional `oath_timeline.gd` helper; other
bosses retain the existing sequential runner. A weak owner reference avoids a
RefCounted ownership cycle.

Melee still resolves through `Fighter.resolve_attack` → `CombatGeometry.overlaps`
→ `Fighter.receive_attack`. Sequence-controlled strikes have individual serials
and consume their contact even on a whiff; neither a repeated overlap nor a
presentation marker replays damage. VFX/animation scripts are not extra melee
damage sources. Timed effects retain the existing effects → receive_attack route.

Polearm, hilt and low-sweep geometry are instance overrides for the named Oath
strike. Shared `CombatRules` damage profiles and other boss attack volumes remain
unchanged. Projectile spawn origins match authored hand/blade locations and their
marked lanes; scoped projectile collision sweeps against the real hurt capsule.
All five shots have unique indices and bounded lifetime. No projectile is replaced
by a hidden melee hit. Facing stops tracking in the existing committed window;
root movement locks its basis and uses the actual collision body and ground query.

Interruption, posture break, execution, phase change, target death and reset clear
the sequence and its effects. Phase transition blocks incoming and outgoing melee
and clears active effects. The once-only finisher's reservation survives ordinary
cancellation; only an actual practice/new-attempt reset clears it.

## Assets and animation pipeline

- `art_source/oath/last_oath_polearm.blend`: editable original blade, socket,
  lacquered shaft, metal collars, grip wrapping and counterweight.
- `assets/weapons/oath/last_oath_polearm.glb`: **3,156 triangles, five materials**;
  proper blade thickness/ridge/edge rather than a flat sword-shaped box.
- `assets/weapons/oath/SOURCE.json`: provenance and export coordinates. No external
  artwork inputs were used for the new polearm. The existing katana's original
  CC0 provenance remains under `assets/weapons/SOURCE.md`.
- `assets/characters/animations/oath_choreography.tres`: **34 editable clips**,
  with anticipation, contact, follow-through/recovery, full-body control tracks,
  explicit palm/blade frame tracks, foot placement keys and contact metadata.
  Existing shared idle/guard/dash/stagger/execution clips and the 65-bone rig are
  reused. These are authored control-key clips, not new mocap or a claim of an
  artist-approved skeletal animation set.
- `tools/build_oath_polearm.py` and `tools/build_oath_animations.gd`: reproducible
  source builders. Runtime loads the saved library and does not overwrite artist
  edits. Preserve manual source changes before deliberately rebuilding.
- `oath_equipment.gd`: active/stowed polearm, active sword and sheathed hilt states.
  Sheath and hilt transforms follow the hip; secondary motion retains the updated
  rest transform. Sheathed hilt geometry uses an instance copy, preserving the
  licensed source mesh.
- `BaseCharacterPose`: scoped two-hand shaft support, separate draw hands, proper
  rest-relative finger curls and contact-time pose alignment. No new skeleton or
  player controller replaces the existing bridge.
- `WeaponTrail` samples the actual active blade segment; sheathed swords do not
  emit ghost trails. Named Oath contacts use those trails instead of the generic
  large swing sticker. Deflection sparks use closest blade-segment contact.

AnimationPreview now has a **The Last Oath** subject option, all 34 clips, existing
0.25×/0.5×/1× playback, front/side/back views, scrub controls and contact readouts.
Switching back rebuilds a clean player preview. Existing frame/HTML export remains.

## Verification and evidence

Godot **4.7.2 stable**, GL Compatibility, desktop Intel Iris Xe. The project still
declares its existing Godot 4.3 feature baseline; a separate 4.3 executable was
not tested. Original Android version/name remains **1.6.0**, version code **7**.

The seven-check runner stores the engine version, full command, exit status and
output in [test_logs](test_logs). It rejects `SCRIPT ERROR`/`ERROR:` even if Godot
returns exit code zero. It runs:

1. Catalog: all 91 definitions execute with bounded lifecycle/cleanup and special
   budget checks; no special reservation replay.
2. Sequence: Stage 54 mapping, 30/60Hz contact clocks, exclusive draw branches,
   full consecutive parries through actual guard commands, Mikiri, jump-safe low
   sweep, committed facing, wall-stopped lunge, phase cleanup/equipment and strict
   once-per-final-heart eligibility. Reflection/gauntlet item activation leaves
   persistent fixture inventory unchanged and both modes remain rewardless.
3. Effects: five unique staggered projectiles at both tick rates, deflection,
   pre-contact lane safety, lane escape, one hit per lane, transition cleanup.
4. Level combat: all 54 existing stage enemies still approach/attack and accept
   real weapon hits after objectives.
5. Animation preview: finite existing clips plus all 34 Oath contact poses,
   reachable palm targets (5.57cm measured maximum; six-centimeter limit), player/boss subject
   switching and no preview combat simulation.
6. Existing animation continuity checks.
7. Existing shared combat/input/stagger/arena checks.

Tests and review tools replace in-memory autoload data with isolated defaults and
redirect possible writes to dedicated `isshin_test_*` profile paths before scene
construction. No test intentionally writes real inventory, progression or settings.

Actual engine captures:

- [Sword exchange, 60Hz](evidence/oath_oathkeepers_exchange-60fps.png)
- [Polearm Standard, 60Hz](evidence/oath_standard_of_ruin-60fps.png)
- [Fivefold Gale](evidence/oath_fivefold_gale-60fps.png)
- [Low-vitality Storm Verdict](evidence/oath_storm_spear_verdict_storm-60fps.png)
- [Polearm contact, side view](evidence/clip-oath-oath_standard_of_ruin_0-1.png)
- [Charged sheath pose](evidence/charge-oath-oath_silent_draw_charged_0-1.png)

`rendered_event_review.json` records fixed 30/60Hz runs of the actual boss scene,
including the stronger low-health lane. `clip_contact_review.json` records the
34 clip/contact inspection results. The final front/side playback at 0.25× and 1×
completed for all 34 current clips after the timing, grip and trail corrections,
with updated contact captures. This is
engine inspection and automated pose evidence, not a professional animation
director's approval. The source costume still shows its pre-existing coarse hems
and intersections. Images below that art bar are not presented as reference-level
finished character artwork.

`adb devices -l` found **no connected device**. No Android frame-time, heat,
10-minute combat run or 30/60 FPS phone-performance claim is made. Simulation
tick-rate tests and desktop captures are not substitutes for those measurements.

## Reproduce

```powershell
godot --headless --path . --editor --import --quit
powershell -NoProfile -ExecutionPolicy Bypass -File tools/test_oath.ps1
godot --path . --script tools/oath_review.gd
godot --path . --script tools/oath_clip_review.gd
godot --path . --script tools/oath_clip_review.gd -- --motion
```

The PowerShell policy flag applies only to that runner process; no system policy
is changed. To rebuild original assets deliberately:

```powershell
& 'C:\Program Files\Blender Foundation\Blender 4.2\blender.exe' --background --python tools/build_oath_polearm.py
godot --headless --path . --script tools/build_oath_animations.gd
godot --headless --path . --script tools/document_oath.gd
```

Keep authoritative contact data and saved animation metadata aligned. The runner
asserts matching clip/contact clocks. Artist pose edits may preserve markers;
retiming markers requires a deliberate data/library update and counterplay tests.

## Remaining release gates

- Meet the supplied graphics benchmark: retopologize/refine the original layered
  costume, correct cloth deformation/skin weights, finish skin/hair/glove detail,
  bake deliberately authored cloth/leather/metal wear and review every transition.
- Refine motion arcs and cloth intersections under full-speed interrupted combat.
  Tests establish reachability/counterplay, not cinematic or mocap-quality motion.
- Device profiling, compression/LOD inspection, thermal testing and long sessions
  on supported Android hardware. Automatic import LODs are not device approval.
- Optional repertoire entries listed above, only if deliberately added and tested.

No source-file extraction, pistol replacement, lightning reversal, extra heart,
global deflect-window increase or package-version increment was made.
