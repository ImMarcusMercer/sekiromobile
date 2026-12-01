# Sekiro-Mobile — Combat Animation and VFX Production Polish

**Purpose:** Implementation handoff for Codex + Blender MCP, following review of `evidence.zip` (2026-11-29). The current combat implementation is a functional baseline, not an approved production-art milestone. Aim for polished, original Japanese fantasy combat motion and effects, approximately 7–8/10 on the project's subjective visual scale. No new Combat Arts until existing ones are refined.

## 1. Read before editing

- Review `REFERENCE_GALLERY.html` and `REFERENCE_INDEX.md`; open the local recordings and contact sheets under `references/project_evidence/`.
- Read `3d_automation.md` and the repository's current CORE, CREATION, NETWORKING, ISSHIN, boss moveset, graphics and animation documents where present. Inspect actual source and tests; current executable contracts supersede stale prose.
- The evidence includes two 21.52-second, 1280×720, 60 FPS MovieWriter recordings of the original and armored samurai visuals, 32 selected PNG frames, six review sheets, JSON metadata and logs. Offline capture is normal-speed playback evidence, not a real-time frame-rate benchmark.
- Previous review estimated character models 7/10, combat mechanics 7.5/10, attack animation 4.5/10, footwork 4/10, weapon handling 5/10, VFX 4.5/10 and impact reactions 4/10. These are subjective review estimates, not measured scores or acceptance results.
- Use external gameplay footage only as visual research. Author original assets and motion; do not extract or redistribute proprietary Sekiro meshes, animation clips, textures or audio.

## 2. Non-negotiable gameplay contracts

Preserve current combat timing, the 180 ms deflect window where still configured, damage and posture values, Focus costs, attack eligibility, recovery/interruption rules, boss final-heart rules, save data, practice-mode economy and authoritative networking interfaces. Do not overwrite working assets or publish a new APK without verifying the build. Use the actual current runtime as the source of truth for timings; earlier review values are not new balance instructions.

- Visuals follow authorized attack, contact, defense and recovery events. Never create a second damage source in an animation, particle emitter, trail or shockwave shader.
- Root-motion presentation must follow collision-aware authoritative movement. Do not teleport characters to make contact look correct.
- Preserve existing special-counter rules and the Last Oath contact metadata. Do not change simulation speed for cosmetic hit-stop.
- Use a reversible staging branch or opt-in visual path. Keep original and samurai rigs operational.

## 3. One Mind — priority animation pass

Baseline: `one_mind.jpg`. Around 6.2–7.2 s in the review, the body appears nearly unchanged across sampled poses. The rapid-cut section needs much stronger speed and weight cues.

| Beat | Authoring instructions |
| --- | --- |
| Preparation | Lower pelvis, bend knees, offset feet, turn hips and torso; left hand meets scabbard, right hand meets hilt. |
| Draw | Explosive collision-aware weight transfer and quickdraw arc; track the visible blade from hilt to tip. |
| Deliberate pause | Preserve the existing 1.3 s pause if confirmed in runtime; add breathing, hand tension and subtle cloth motion without implying extra contacts. |
| Rapid cuts | Short-lived intersecting, tapered slash traces, directional impact cues; use actual authorized contact events rather than a decorative hit count. |
| Finisher | Full-body pivot, decisive horizontal arc, weight transfer, follow-through and grounded return to guard. |

Test interruptions, transitions into and out of the stance, both rigs, visual scabbard clearance, and every authored contact. See timestamped external references in the index.

## 4. Mortal Draw — animation and red-black VFX

Baseline: `mortal_draw.jpg`. Replace the smooth ribbon-like impression with a physically forceful full-body attack and layered supernatural effect.

- First and second attacks must have distinguishable preparation, direction, footwork and recovery. Use the approved weapon directions and timestamps in source; do not invent additional hits.
- Animate strong hip and shoulder rotation, advancing step where authorized, correct two-hand grip, acceleration and visible follow-through.
- Primary arc: irregular dark core with tapered crimson cutting edge. Secondary: sparse fragments, turbulent black wisps and red streaks; brief ground dust and directional impact burst. Use original textures and shaders.
- Drive arc geometry from sampled weapon transforms or the authoritative effect path. Distinguish the physical blade contact from the extended energy hit region. Fade by age and distance; avoid full-screen red wash.
- Review reported 50 Focus, 140–180 HP per cut and 6.5 m reach against current source. Two landed cuts would yield 280–360 HP before applicable modifiers under that reported configuration. Flag balance for a separate playtest; do not silently retune.
- Do not include any previously quarantined CC BY-NC Mortal Blade model in a commercial release; preserve the mechanic with cleared or original visual assets.

## 5. Dragon Flash — wind pressure presentation

Baseline: `dragon_flash.jpg`. Existing two-wave implementation is mechanically useful, but thin white lines and obvious lane markers do not communicate powerful compressed air.

- Prepare the sword with an intentional body pose and wind gathering near the blade.
- Use a strong full-body downward/diagonal cut, matching the actual move direction in source. Keep the initial blade contact and two wave launches distinct.
- Shape the traveling effect with tapered translucent geometry, animated noise and sparse streaks. Show the second wave as a delayed separate pressure pulse, not a duplicate damage source.
- Add brief ground dust and wind dissipation. Retain readable warning markers where they are required for counterplay.
- Do not enlarge the hit region just to fit an impressive effect. Validate collision, spacing, deflection and exactly-once resolution for each authorized event.

## 6. Sweep counter and head stomp

Baseline: `stomp.jpg`. Replace upright airborne poses with athletic anticipation, flight, contact and landing.

| Beat | Required pose |
| --- | --- |
| Preparation | Knee bend and hip compression, body aligned for jump. |
| Takeoff | Leg extension, arms balance, feet lift naturally. |
| Flight | Tucked knees, torso adjusts to target; retain directional movement. |
| Stomp | Extend one foot toward the eligible target's upper body; bounded target-relative IK, no teleport. |
| Contact | Brief compression and matching enemy reaction on existing contact event. |
| Rebound | Push away using current joystick/neutral behavior. |
| Landing | Bend knees to absorb impact, restore guard and grounded locomotion. |

Preserve the reported +90 posture reward, one-use limitation, directional and neutral-drop behavior, subject to confirming these values in source. Test eligible and ineligible targets, interruption, misses and 30/60 Hz. Correct penetration and foot alignment without changing player collision or the counter's authority.

## 7. Global animation quality

Every substantial attack needs anticipation → acceleration → contact → follow-through → recovery. Animate the entire body, not just the sword arm. Include pelvis transfer, torso twist, shoulders, planted pivots, wrist orientation, hands on the hilt, head tracking and bounded cloth secondary motion. Preserve existing attack cadence and movement authority.

Use Blender MCP to inspect imported rigs, retarget existing licensed clips, author editable full-body keyframes and review deformations. Keep per-actor corrections for original and samurai models. Tripo is optional for missing geometry, not the primary choreography tool. Follow `3d_automation.md`; ask before any credit-consuming or external-upload operation. Preserve source provenance and license records.

Inspect foot sliding, elbow/shoulder collapse, wrist twisting, grip drift, scabbard clipping, starts/stops, rapid transitions, interrupted attacks, dodges, guards, staggers and deathblows. Test extreme poses and normal gameplay camera, not just neutral previews. Do not mask defects with flashes.

## 8. Signature sword clashes

| Element | Normal block | Perfect deflect |
| --- | --- | --- |
| Sparks | Restrained contact sparks | Sharp directional gold/orange burst |
| Flash | Small brief flash | Bright short-lived contact flash |
| Recoil | Absorb impact | Redirect blade with clear return-to-guard motion |
| Audio | Heavier metallic clang | Crisp recognizable ring |
| Camera | Minimal | Optional small visual impulse, respecting reduced motion |

Place effects at actual weapon contact, not body center. For projectile deflections, use authorized projectile contact. Optional cosmetic hit-stop must not change the authoritative clock, input windows or replication; omit if it cannot be safely isolated. Avoid long flashes that obscure telegraphs.

## 9. Mobile rendering and asset integration

Retain GL Compatibility unless a separate renderer decision is approved. Support Low/Medium/High: vary particle counts, trail subdivision, transparency layers and optional lighting; keep the same contact cues and gameplay at every preset. Prefer pooled short-lived effects, shared materials and compact textures; avoid overdraw-heavy smoke and expensive post-processing. Free unused resources on scene exit. Use current quality manager rather than duplicate settings systems.

## 10. Verification and acceptance

Run existing mechanics, boss-sequence, network, windup and pose tests. Preserve the reported `mortal-blade-combat-recovery-20` network contract unless explicitly migrated. The evidence reports 30/60 Hz checks and 488 sampled reference poses, but these do not prove correct mesh-level grip or cloth clearance. APK rebuild and physical Android testing remain pending in supplied metadata.

- [ ] One Mind: complete draw, intentional pause, rapid contacts, finisher and recovery on both rigs.
- [ ] Mortal Draw: two distinguishable cuts; red-black layered VFX; range, cost and damage unchanged.
- [ ] Dragon Flash: two readable waves; no duplicate damage; wind effects follow timing.
- [ ] Head stomp: preparation, foot contact, rebound and landing; directional and neutral cases; no duplicated reward.
- [ ] Normal block and perfect deflect visibly/audibly distinct, including consecutive exchanges.
- [ ] All clips transition and interrupt cleanly without sliding, snapping or major clipping.
- [ ] Contact events match blade/weapon motion; visual assets cannot independently apply damage.
- [ ] Regression checks pass at supported simulation rates; record actual commands and results.
- [ ] Record matched before/after normal-speed footage at same camera, seed and playback speed; include side/close-up and gameplay-camera views in upgraded Japanese maps.
- [ ] Benchmark actual real-time Android gameplay on named devices at each preset: frame times, memory, thermals, stability, responsiveness. If unavailable, explicitly mark pending; offline 60 FPS is not measured device FPS.

## 11. Deliverables and work order

1. Inspect source, baseline clips and contact-event data; record current behavior before changes.
2. Author full-body animation corrections; verify one complete attack end-to-end before expanding.
3. Polish perfect deflect and impact feedback, then Mortal Draw, One Mind, Dragon Flash and stomp.
4. Test both character rigs, all presets, boss sequences and real gameplay in the upgraded arenas.
5. Deliver changed project files, editable Blender sources, Godot clips/materials, source-license notes, matched captures, test results and unresolved issues. Update `ANIMATION_INTEGRATION.md` and create `COMBAT_POLISH_UPDATE.md` with per-move completion status.

Do not report production-quality motion based on automated tests alone. Keep the visual milestone pending until reviewed against actual gameplay evidence. Do not claim Android validation without physical-device results. No new moves, balance redesign, progression changes or unrelated map overhaul within this task.
