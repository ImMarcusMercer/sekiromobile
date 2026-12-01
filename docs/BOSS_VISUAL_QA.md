# Bridge Guardian Low-only visual QA

**29 November Last Oath storm/sidearm addendum:** [New mechanic and evidence](OATH_STORM_AND_SIDEARM.md) cover a rigid original sidearm, five-shot gun volley and the jump/suspended-channel/lightning-slash sequence with airborne catch/return or three-second failure shock. The new prop has an editable Blender source, a 4,916-triangle/four-surface GLB and parameter-based materials. Existing character meshes are retained. Actual Godot GL Compatibility images, a scripted 26-second movie and 30/60/120 Hz tests are provided; neither finger/cloth perfection nor named physical Android performance is certified. This does not promote the separate Guardian pilot or declare production art complete.

**29 November two-boss reference addendum:** [Dusk/Last Oath implementation](BOSS_REFERENCE_IMPLEMENTATION.md) and [actual GL comparison](boss_pressure_evidence/index.html) include 924 finite deformation samples, Dusk native palm checks, approximately 3.4 cm support-foot drift during a committed advance, two matched 50-second gameplay movies, and a separate scripted heart-transition/lightning demonstration. Existing meshes are retained; this does not promote the Guardian pilot or certify finger/cloth intersection quality. The broader Samurai-player grip regression still fails on both the preserved baseline and updated build. Physical Android frame-time/memory/thermal and subjective visual approval remain pending.

**29 November combat-presentation addendum:** [Combat polish review](combat_polish_evidence/index.html) and [report](COMBAT_POLISH_UPDATE.md) cover original full-body controls on the existing player rigs and Dusk Father Dragon Flash, plus contact VFX. Both-rig signature clearance (488 samples), guard clearance (1,320 samples), existing Oath choreography/authority tests and Android resource-export checks pass. The owner explicitly changed the sweep reward to zero on the first jump and 90 on the higher second jump; the rules fingerprint records it. No new Guardian geometry was promoted. Owner art approval and physical-device frame-time/memory/thermal evidence remain pending. The older Guardian-specific results below retain their original date and scope.

Decision: **technical_test ? no production promotion**. Date: 2026-11-27. Source: Female Warrior / Chenchanchong, [publisher model](https://sketchfab.com/3d-models/female-warrior-4146f2baae544bde97a1cfa2d3c16b28), CC BY 4.0 listing confirmed in the saved publisher API response. Original SHA-256: `bb8b74da1d404093623f4365fab13a167b26d76f2793d4a409ce1756377a8719`. Candidate SHA-256: `02db95969e87e54ebc48d55b5d783ea4101f88d24f8516de40b6442fe9fff0fd`. Blender 4.2.3 LTS; Godot 4.7.2-stable (official); GL Compatibility.

## Executed checks

- Native 76-bone skin driven by the existing 65-bone gameplay skeleton; <=4 nonzero weights and no unweighted skinned vertices in Blender.
- 60 samples across idle, locomotion, guard, light/heavy, thrust/sweep, deflect, hit, stagger and victim clips. Maximum sampled joint-position difference from the live adapter: **0.00000385 m**. Maximum recorded palm proxy error: **0.00000073 m**. These are proxy metrics, not proof of flawless fingers/cloth.
- 30-second simulated idle; walk, strafe, run, stop and turns; ten actual block contacts and a perfect deflection; all six current Guardian move IDs completed; current spear-controller presentation; actual Mikiri and jump counter; posture-break and deathblow poses; 2-to-1-heart phase transition.
- Same hurt capsule and unchanged network/combat fingerprint before/after: `6541a920140d0bee41a7246ae7aabfff2e18f4b620c32555fb7a8d8dd7cc6bd5`.
- Real user save-file hashes unchanged. Fixture-specific settings files were used. Store/save, special-skill, advanced-AI and network-compatibility regressions passed separately.
- Low/Medium/High resolve to the same Low resource. A separate headless check covers changing quality during an active attack without replacing/cancelling the actor.
- Android export exclusions tested with an actual resource-pack build. No APK/AAB promotion performed for this candidate.

The automation comparison originally reported a hand mismatch because manually sampled BoneAttachment sockets were stale. The test was corrected to synchronize the same input skeleton and weapon attachments; the genuine Blender export passes. No source rig correction was required.

## Guardian sequence coverage

| Move ID | Simulated seconds | Catalog estimate seconds |
|---|---:|---:|
| `guardian_bridge_lantern_dance` | 3.633 | 3.600 |
| `guardian_railing_spear` | 1.750 | 1.750 |
| `guardian_river_moon_sweep` | 1.917 | 1.920 |
| `guardian_ferrying_reversal` | 1.767 | 1.760 |
| `guardian_shade_of_the_span` | 2.000 | 2.500 |
| `guardian_rotten_current` | 2.333 | 2.350 |

Catalog durations are existing estimates. The lane/decoy effect clocks use their existing handlers; the harness advances them once per simulated tick, rather than creating a second effect or damage path. Estimate differences are reported rather than changing gameplay to match an estimate.

## Visual and performance evidence

Actual Blender: front/back/side, explicit mesh wireframe and forearm/calf stress bend. Actual Godot: matching views, before image, presets, move contacts and finisher pose. [Browse evidence](3d_automation_evidence/index.html). [Normal-speed recording](3d_automation_evidence/guardian.mp4).

Fixed-frame Godot capture on Intel Iris Xe / i5-1235U. Not a phone or real-time FPS benchmark.

The captured front scene reports 23.0 total draw calls and 322283070.0 texture bytes through Godot's desktop monitors. These include the whole test scene, player resources, lighting/shadows and UI; they are not an isolated character cost or phone memory measurement. All capture counters are in `godot-report.json`.

Known limitations: artistic acceptance and sustained named-phone FPS/p95/memory/thermal testing remain pending. The Blender exporter reports repeated image-sampler settings; compare map filtering under motion before promotion. The source has no animation clips; runtime motion comes from the existing controls and adapter. The test room is not a campaign/arena art update. Bone/grip metrics cannot certify anatomy, cloth folds or foot sliding by themselves. Fixed-frame MovieWriter completed after a low-disk warning; it is not a frame-rate benchmark.

No automatic Tripo generation or uploading is part of this pilot. Component provenance must still be reviewed before production use. Keep original live assets as fallback until the owner accepts the concrete evidence and applicable gates pass.


Observed visual limitation: the grip close-up shows fingers extending away from the polearm rather than wrapping naturally around it. The numerical palm/joint alignment check does not certify finger articulation. Keep this pilot staged until that polish and owner/device review pass.
## Separate combat-reference QA — 29 November 2026

[Reference combat update](REFERENCE_COMBAT_UPDATE.md) and [engine evidence gallery](reference_combat_evidence/index.html) cover Original/Samurai guards, held draw, One Mind, new Mortal Draw, and the existing live Dusk Father using Dragon Flash. These checks do not change the Bridge Guardian Low-only pilot's approval status. No new character mesh was promoted. The evidence includes 488 conservative reference-pose samples, 1,320 guard samples, actual GL Compatibility screenshots and offline normal-speed simulation recordings. Mesh-level/finger/cloth perfection and named physical-device frame-time/memory/thermal acceptance remain unverified.

## Runtime combat follow-up — 29 November 2026

[Updated combat report](COMBAT_FOLLOWUP_UPDATE.md) and [engine gallery](combat_followup_evidence/index.html) cover the slash-before-shockwave Dragon Flash, projected Mortal Draw, low circular sweeps and directional/neutral repeat jump counter. Existing live character rigs are retained; no new model is promoted and the Guardian pilot decision above is unchanged. Recordings are offline Godot GL Compatibility captures at normal simulation playback speed. Physical Android performance, finger/cloth and final subjective contact polish remain pending.
