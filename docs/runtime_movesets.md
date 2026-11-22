# Runtime named-move recipes

Generated from BossMoveCatalog. All 91 definitions are exercised by `tests/boss_move_catalog_smoke.gd`. This is execution/lifecycle evidence, not approval of final visual quality.

For bosses other than The Last Oath, melee steps use existing CombatRules damage and geometry. `tell` is a minimum startup; existing longer thrust/sweep tells take priority. Each sequential step waits for the preceding recovery and its explicit gap. Ordinary named strikes stop tracking 0.12 seconds before impact; perilous strikes commit at launch. Effects mark their destination before activation, use shared Fighter damage/counters, and have bounded lifetime. Generic effects currently use 35 HP/45 posture for projectiles and 65 HP/75 posture for area contact. Ring bursts require evasion; ordinary projectile hits support guard and deflect. The Last Oath's absolute timelines and instance-only polearm geometry are documented below.

| Runtime ID | Style / phase | Category | Ordered steps (minimum tell; gap) | Final recovery | Cooldown | Condition |
| --- | --- | --- | --- | --- | --- | --- |
| `warden_gatebreaker` | warden / 1+ | ordinary | overhead_cut -> cross_cut -> heavy gap=0.22s | 0.75s | 8.0s | none |
| `warden_iron_circuit` | warden / 1+ | ordinary | cross_cut -> rising_cut gap=0.08s | 0.5s | 6.0s | none |
| `warden_last_gate_heavy` | warden / 2+ | ordinary | advancing -> advancing gap=0.12s -> heavy gap=0.22s | 1.0s | 10.0s | none |
| `warden_gate_line_charge` | warden / 1+ | special | thrust tell>=0.85s | 0.9s | 10.0s | none |
| `warden_low_barricade` | warden / 1+ | special | sweep tell>=0.7s | 0.65s | 10.0s | none |
| `warden_broken_parry_retort` | warden / 2+ | ordinary | overhead_cut tell>=0.48s gap=0.22s | 0.65s | 7.0s | deflected |
| `warden_last_gate_thrust` | warden / 2+ | special | advancing tell>=0.55s -> advancing tell>=0.55s gap=0.12s -> thrust tell>=0.85s gap=0.22s | 1.0s | 10.0s | none |
| `storm_heirs_seven_beats` | storm / 1+ | ordinary | double_cut -> cross_cut -> rising_cut -> light -> light_reverse gap=0.3s | 0.55s | 7.0s | none |
| `storm_storm_piercer` | storm / 1+ | special | thrust tell>=0.7s | 0.75s | 10.0s | none |
| `storm_falling_crest` | storm / 1+ | special | aerial tell>=0.58s -> sweep tell>=0.52s gap=0.15s | 0.7s | 10.0s | none |
| `colossus_reed_cage_grasp` | colossus / 1+ | special | grab tell>=0.85s | 1.1s | 10.0s | none |
| `colossus_mire_roller` | colossus / 1+ | special | sweep tell>=0.9s | 1s | 10.0s | none |
| `colossus_sunken_blade_dirge` | colossus / 2+ | ordinary | cross_cut tell>=0.78s -> rising_cut -> overhead_cut tell>=0.65s gap=0.35s | 1.3s | 7.0s | none |
| `mist_veiled_measure` | mist / 1+ | ordinary | light tell>=0.65s -> light_reverse -> cross_cut -> light_reverse tell>=0.45s gap=0.28s | 0.55s | 7.0s | none |
| `mist_low_moon_passage` | mist / 1+ | special | sweep tell>=0.76s | 0.7s | 10.0s | none |
| `mist_needle_through_fog` | mist / 1+ | special | thrust tell>=0.9s | 0.8s | 10.0s | none |
| `mist_processional_retreat` | mist / 1+ | ordinary | rising_cut tell>=0.55s -> retreat -> cross_cut tell>=0.65s gap=0.2s | 0.7s | 7.0s | none |
| `mist_grieving_circle` | mist / 2+ | special | sweep tell>=0.8s -> overhead_cut tell>=0.5s gap=0.2s | 0.85s | 10.0s | none |
| `father_veterans_test` | father / 1+ | ordinary | light tell>=0.55s -> light_reverse gap=0.25s | 0.55s | 7.0s | none |
| `father_oathbreaker_point` | father / 1+ | special | thrust tell>=0.8s | 0.8s | 10.0s | none |
| `father_mercy_trap` | father / 2+ | special | sweep tell>=0.85s | 0.9s | 10.0s | none |
| `guardian_bridge_lantern_dance` | guardian / 1+ | ordinary | cross_cut tell>=0.63s -> light_reverse -> cross_cut -> rising_cut -> overhead_cut tell>=0.5s gap=0.28s | 0.65s | 7.0s | none |
| `guardian_railing_spear` | guardian / 1+ | special | thrust tell>=0.95s | 0.8s | 10.0s | none |
| `guardian_river_moon_sweep` | guardian / 1+ | special | sweep tell>=0.75s | 0.65s | 10.0s | none |
| `guardian_ferrying_reversal` | guardian / 1+ | ordinary | retreat -> rising_cut tell>=0.6s gap=0.2s | 0.6s | 7.0s | none |
| `dragon_crane_line_pierce` | dragon / 1+ | special | thrust tell>=0.95s | 0.9s | 10.0s | none |
| `veil_silkstep_waltz` | veil / 1+ | ordinary | light tell>=0.48s -> light_reverse -> cross_cut | 0.6s | 7.0s | none |
| `veil_falling_veil` | veil / 1+ | special | grab tell>=1.0s | 0.9s | 10.0s | none |
| `veil_moon_thread_sweep` | veil / 2+ | special | light -> light_reverse -> sweep tell>=0.75s gap=0.1s | 0.8s | 10.0s | none |
| `memory_reversal_lesson` | memory / 1+ | ordinary | cross_cut tell>=0.5s -> light -> light_reverse | 0.7s | 7.0s | counter_deflect |
| `memory_lost_son_thrust` | memory / 1+ | special | retreat -> thrust tell>=0.85s gap=0.2s | 0.8s | 10.0s | none |
| `memory_phoenix_lantern_sweep` | memory / 2+ | special | sweep tell>=0.95s | 0.9s | 10.0s | none |
| `demon_cinder_fist` | demon / 1+ | ordinary | heavy tell>=0.85s -> heavy -> overhead_cut tell>=0.95s gap=0.15s | 1.0s | 7.0s | none |
| `demon_singe_stampede` | demon / 1+ | special | sweep tell>=1.05s | 1.1s | 10.0s | none |
| `novice_training_phrase` | novice / 1+ | ordinary | light tell>=0.75s -> light_reverse | 0.7s | 7.0s | none |
| `scout_training_phrase` | scout / 1+ | ordinary | advancing tell>=0.6s -> retreat | 0.7s | 7.0s | none |
| `sentinel_training_phrase` | sentinel / 1+ | ordinary | cross_cut tell>=0.7s | 0.7s | 7.0s | none |
| `elite_training_phrase` | elite / 1+ | ordinary | light -> light_reverse -> overhead_cut tell>=0.5s gap=0.3s | 0.7s | 7.0s | none |
| `hound_training_phrase` | hound / 1+ | ordinary | bite tell>=0.65s | 0.7s | 7.0s | none |
| `rooster_training_phrase` | rooster / 1+ | ordinary | peck tell>=0.6s | 0.7s | 7.0s | none |
| `storm_gale_thread` | storm / 1+ | ordinary | retreat -> projectiles x2 tell>=0.65s | 0.7s | 10.0s | none |
| `storm_crosswind_return` | storm / 2+ | ordinary | relocate tell>=0.75s -> projectiles tell>=0.75s -> advancing -> light_reverse | 0.6s | 10.0s | none |
| `storm_charged_tempest` | storm / 2+ | special | lanes x2 [lightning] tell>=1.1s | 1.0s | 10.0s | none |
| `illusion_echo_step_cut` | illusion / 1+ | ordinary | retreat -> relocate tell>=0.65s -> light_reverse -> double_cut | 0.6s | 10.0s | none |
| `illusion_resonance_needle` | illusion / 1+ | special | thrust tell>=0.85s | 0.75s | 10.0s | none |
| `illusion_bell_ring_spin` | illusion / 1+ | special | ring [spin] tell>=0.95s | 0.9s | 10.0s | none |
| `illusion_false_procession` | illusion / 2+ | ordinary | decoys x2 tell>=0.85s -> cross_cut | 0.6s | 10.0s | none |
| `illusion_keepers_refrain` | illusion / 2+ | ordinary | double_cut -> rising_cut gap=0.35s -> retreat | 0.7s | 10.0s | none |
| `colossus_boghand_slam` | colossus / 1+ | ordinary | heavy tell>=0.95s | 1.2s | 10.0s | none |
| `colossus_mudburst_heave` | colossus / 1+ | ordinary | patches tell>=1.2s | 1.2s | 10.0s | none |
| `colossus_hollow_marsh_cry` | colossus / 2+ | ordinary | ring tell>=1.15s | 1.2s | 10.0s | none |
| `mist_mist_mirror_cross` | mist / 2+ | ordinary | decoys x2 tell>=1.0s -> cross_cut | 0.8s | 10.0s | none |
| `father_ashmark_toss` | father / 1+ | ordinary | projectiles tell>=0.8s -> advancing tell>=0.5s | 0.8s | 10.0s | none |
| `father_stolen_footing` | father / 1+ | ordinary | advancing tell>=0.75s -> heavy | 0.85s | 10.0s | healing |
| `father_raven_dust_veil` | father / 2+ | ordinary | smoke tell>=1.0s -> relocate tell>=0.8s -> cross_cut | 0.6s | 10.0s | none |
| `guardian_shade_of_the_span` | guardian / 2+ | ordinary | decoys x2 tell>=1.0s -> advancing | 0.8s | 10.0s | none |
| `guardian_rotten_current` | guardian / 2+ | ordinary | lanes tell>=1.1s | 1.0s | 10.0s | none |
| `dragon_celestial_windcut` | dragon / 1+ | ordinary | projectiles x3 tell>=1.0s | 1.0s | 10.0s | none |
| `dragon_halo_sweep` | dragon / 1+ | special | ring [spin] tell>=1.2s | 1.1s | 10.0s | none |
| `dragon_cloudfall_pattern` | dragon / 1+ | ordinary | patches x3 tell>=0.9s | 1.0s | 10.0s | none |
| `dragon_thunder_root` | dragon / 2+ | special | lanes x2 [lightning] tell>=1.2s | 1.2s | 10.0s | none |
| `dragon_heavens_answer` | dragon / 2+ | special | patches [lightning] tell>=1.5s | 1.2s | 10.0s | none |
| `veil_ribbon_kunai` | veil / 1+ | ordinary | projectiles x3 tell>=0.75s | 0.8s | 10.0s | none |
| `veil_curtain_call` | veil / 2+ | ordinary | decoys x2 tell>=1.1s -> advancing | 0.7s | 10.0s | none |
| `memory_cinder_powder` | memory / 1+ | ordinary | smoke tell>=0.9s -> overhead_cut tell>=0.65s | 0.8s | 10.0s | none |
| `memory_kite_shadow` | memory / 2+ | ordinary | relocate tell>=1.0s -> cross_cut | 0.8s | 10.0s | none |
| `demon_ashfall_bombardment` | demon / 1+ | ordinary | patches x3 tell>=1.0s | 1.2s | 10.0s | none |
| `demon_cremation_leap` | demon / 2+ | ordinary | aerial tell>=1.3s -> patches tell>=0.6s | 1.0s | 10.0s | none |
| `demon_sootfire_corridor` | demon / 2+ | ordinary | lanes tell>=1.1s | 1.0s | 10.0s | none |
| `hunter_training_phrase` | hunter / 1+ | ordinary | projectiles tell>=0.9s | 0.8s | 10.0s | none |
| `shinobi_training_phrase` | shinobi / 1+ | ordinary | retreat -> advancing tell>=0.6s | 0.8s | 10.0s | none |
| `twins_first_beast_fang_rush` | twins / 1+ | ordinary | bite tell>=0.72s -> bite -> bite -> advancing tell>=0.72s | 1.0s | 9.0s | none; beast 1 |
| `twins_first_beast_cornered_grab` | twins / 1+ | special | grab tell>=0.82s | 1.0s | 9.0s | none; beast 1 |
| `twins_second_beast_mirror_pounce` | twins / 1+ | ordinary | relocate tell>=0.7s -> advancing tell>=0.7s | 1.0s | 9.0s | none; beast 2 |
| `twins_second_beast_howling_sweep` | twins / 1+ | special | sweep tell>=0.76s -> bite | 1.0s | 9.0s | none; beast 2 |
| `twins_second_beast_desperate_leap` | twins / 1+ | ordinary | aerial tell>=1.0s -> patches tell>=0.8s | 1.0s | 9.0s | none; beast 2 |
| `demon_final_ember_ring` | demon / 2+ | special | ring [spin] [two escape gaps] tell>=1.4s | 1.2s | 15.0s | once; HP <= 40% |


## The Last Oath — ISSHIN.md timelines

The Last Oath uses absolute contact clocks; other bosses retain the sequential minimum-startup recipes above. Times below are original authored values, not measurements of Sekiro footage. Each melee contact uses Fighter's single-hit route. S is restricted to pre-final hearts; P/L is restricted to the final heart.

| Runtime ID | Tier | Category | Contact / spawn times from sequence start | Duration | Cooldown |
| --- | --- | --- | --- | --- | --- |
| `oath_oathkeepers_exchange` | S | ordinary | cross_cut 0.54s (sword); light_reverse 0.88s (sword); cross_cut 1.22s (sword); heavy 1.82s (sword) | 2.47s | 8.0s |
| `oath_silent_draw` | S | ordinary | cross_cut 0.82s (sword); light_reverse 1.16s (sword) | 1.60s | 8.0s |
| `oath_silent_draw_charged` | S | special | cross_cut 2.80s (sword); light_reverse 3.14s (sword) | 3.78s | 12.0s |
| `oath_vow_piercer` | S | special | thrust 1.00s (sword) | 1.65s | 10.0s |
| `oath_parry_retort` | S | special | cross_cut 0.46s (sword); light 0.78s (sword); thrust 1.39s (sword) | 1.85s | 10.0s |
| `oath_wind_cleaving_oath` | S | ordinary | shot 1 1.25s | 2.05s | 10.0s |
| `oath_standard_of_ruin` | P/L | ordinary | cross_cut 0.85s (polearm); rising_cut 1.38s (polearm); overhead_cut 1.86s (polearm) | 2.65s | 8.0s |
| `oath_mixed_standard` | P/L | ordinary | cross_cut 0.52s (sword); light_reverse 0.86s (sword); cross_cut 1.47s (polearm); overhead_cut 1.99s (polearm); cross_cut 2.65s (polearm) | 3.25s | 10.0s |
| `oath_fivefold_gale` | P/L | ordinary | shot 1 0.82s; shot 2 0.99s; shot 3 1.16s; shot 4 1.33s; shot 5 1.50s | 2.85s | 10.0s |
| `oath_fivefold_gale_thrust` | P/L | special | shot 1 0.82s; shot 2 0.99s; shot 3 1.16s; shot 4 1.33s; shot 5 1.50s; thrust 2.18s (polearm) | 2.85s | 12.0s |
| `oath_storm_spear_verdict` | P/L | special | lanes 1.80s | 2.65s | 12.0s |
| `oath_last_breath_reprise` | P/L | ordinary | cross_cut 0.62s (sword); cross_cut 1.35s (polearm); overhead_cut 2.48s (polearm) | 3.35s | 20.0s |
| `oath_retreating_standard` | P/L | ordinary | retreat 0.45s (polearm) | 1.15s | 8.0s |
| `oath_leaping_standard` | P/L | ordinary | overhead_cut 1.10s (polearm) | 1.85s | 12.0s |

Charged Silent Draw chooses once at 1.60s: range <=1.8m replaces both far cuts with a 1.95s hilt strike and 2.60s low sweep, ending 3.25s; otherwise the 2.80/3.14s crossing cuts remain with the committed 2.62–2.80s advance. The reservation is consumed before either branch. Silent Draw's normal two-cut variant is announced before contact.

Sword beats use >=340ms spacing where a fresh deflection is needed, retaining the shared 180ms input window and 260ms parry reaction. These retimings replace the tighter proposals in ISSHIN.md so repeated guard inputs can succeed at 30Hz; the sequence tests exercise real guard commands, not an enlarged deflect timer.

Storm-Spear Verdict below 35% final-heart vitality uses one 1.85s lane contact, charged steel and a brighter lane, ending 2.75s. Last Breath Reprise requires strict <35% vitality and reserves its one use at selection, retaining that reservation on interruption. Its final overhead holds from 1.95s to 2.40s, hits at 2.48s and recovers until 3.35s. No extra heart or lightning-return input was added.

See [implementation evidence](isshin/IMPLEMENTATION.md) and [next graphics quality target](art_overhaul/NEXT_GRAPHICS_TARGET.md). Optional S07/S08, P07/P08 and L03 remain unimplemented; the mixed P02 string has no hidden optional thrust.
