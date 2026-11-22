# New moveset integration inventory

Generated from the preserved move tables in `task4.md`. Planned IDs reserve names for implementation; they are not valid attack commands until integrated. Existing generic combat attack IDs remain compatible.

All combat rows below now have executable first-pass patterns; Sealing Lanterns is an encounter objective rather than an attack. First-pass integration does not mean the complete proposed animation, weapon, or encounter presentation is finished. See the remaining differences in task4.md and the exact runtime recipes in docs/runtime_movesets.md. Eight normal-enemy phrases and the alternate Last-Gate thrust branch are also integrated.

| Stable move ID | Style | Proposed move | Integration status |
| --- | --- | --- | --- |
| `warden_gatebreaker` | warden | Gatebreaker Cadence | Executable first pass; bespoke presentation pending |
| `warden_iron_circuit` | warden | Iron Circuit | Executable first pass; bespoke presentation pending |
| `warden_gate_line_charge` | warden | Gate-Line Charge | Executable first pass; bespoke presentation pending |
| `warden_low_barricade` | warden | Low Barricade | Executable first pass; bespoke presentation pending |
| `warden_broken_parry_retort` | warden | Broken-Parry Retort | Executable first pass; bespoke presentation pending |
| `warden_last_gate_heavy` | warden | Last-Gate Advance | Executable first pass; bespoke presentation pending |
| `storm_heirs_seven_beats` | storm | Heir’s Seven Beats | Executable first pass; bespoke presentation pending |
| `storm_gale_thread` | storm | Gale Thread | Executable first pass; bespoke presentation pending |
| `storm_storm_piercer` | storm | Storm-Piercer | Executable first pass; bespoke presentation pending |
| `storm_falling_crest` | storm | Falling Crest | Executable first pass; bespoke presentation pending |
| `storm_crosswind_return` | storm | Crosswind Return | Executable first pass; bespoke presentation pending |
| `storm_charged_tempest` | storm | Charged Tempest | Executable first pass; bespoke presentation pending |
| `illusion_sealing_lanterns` | illusion | Sealing Lanterns | Encounter integrated: any-order lantern seals; puzzle decoy presentation pending |
| `illusion_echo_step_cut` | illusion | Echo-Step Cut | Executable first pass; bespoke presentation pending |
| `illusion_resonance_needle` | illusion | Resonance Needle | Executable first pass; bespoke presentation pending |
| `illusion_bell_ring_spin` | illusion | Bell-Ring Spin | Executable first pass; bespoke presentation pending |
| `illusion_false_procession` | illusion | False Procession | Executable first pass; bespoke presentation pending |
| `illusion_keepers_refrain` | illusion | Keeper’s Refrain | Executable first pass; bespoke presentation pending |
| `colossus_boghand_slam` | colossus | Boghand Slam | Executable first pass; bespoke presentation pending |
| `colossus_mire_roller` | colossus | Mire-Roller | Executable first pass; bespoke presentation pending |
| `colossus_reed_cage_grasp` | colossus | Reed-Cage Grasp | Executable first pass; bespoke presentation pending |
| `colossus_mudburst_heave` | colossus | Mudburst Heave | Executable first pass; bespoke presentation pending |
| `colossus_sunken_blade_dirge` | colossus | Sunken Blade Dirge | Executable first pass; bespoke presentation pending |
| `colossus_hollow_marsh_cry` | colossus | Hollow Marsh Cry | Executable first pass; bespoke presentation pending |
| `mist_veiled_measure` | mist | Veiled Measure | Executable first pass; bespoke presentation pending |
| `mist_low_moon_passage` | mist | Low-Moon Passage | Executable first pass; bespoke presentation pending |
| `mist_needle_through_fog` | mist | Needle Through Fog | Executable first pass; bespoke presentation pending |
| `mist_processional_retreat` | mist | Processional Retreat | Executable first pass; bespoke presentation pending |
| `mist_mist_mirror_cross` | mist | Mist-Mirror Cross | Executable first pass; bespoke presentation pending |
| `mist_grieving_circle` | mist | Grieving Circle | Executable first pass; bespoke presentation pending |
| `father_veterans_test` | father | Veteran’s Test | Executable first pass; bespoke presentation pending |
| `father_ashmark_toss` | father | Ashmark Toss | Executable first pass; bespoke presentation pending |
| `father_stolen_footing` | father | Stolen Footing | Executable first pass; bespoke presentation pending |
| `father_oathbreaker_point` | father | Oathbreaker Point | Executable first pass; bespoke presentation pending |
| `father_raven_dust_veil` | father | Raven-Dust Veil | Executable first pass; bespoke presentation pending |
| `father_mercy_trap` | father | Mercy Trap | Executable first pass; bespoke presentation pending |
| `guardian_bridge_lantern_dance` | guardian | Bridge-Lantern Dance | Executable first pass; bespoke presentation pending |
| `guardian_railing_spear` | guardian | Railing Spear | Executable first pass; bespoke presentation pending |
| `guardian_river_moon_sweep` | guardian | River-Moon Sweep | Executable first pass; bespoke presentation pending |
| `guardian_ferrying_reversal` | guardian | Ferrying Reversal | Executable first pass; bespoke presentation pending |
| `guardian_shade_of_the_span` | guardian | Shade of the Span | Executable first pass; bespoke presentation pending |
| `guardian_rotten_current` | guardian | Rotten Current | Executable first pass; bespoke presentation pending |
| `dragon_celestial_windcut` | dragon | Celestial Windcut | Executable first pass; bespoke presentation pending |
| `dragon_crane_line_pierce` | dragon | Crane-Line Pierce | Executable first pass; bespoke presentation pending |
| `dragon_halo_sweep` | dragon | Halo Sweep | Executable first pass; bespoke presentation pending |
| `dragon_cloudfall_pattern` | dragon | Cloudfall Pattern | Executable first pass; bespoke presentation pending |
| `dragon_thunder_root` | dragon | Thunder Root | Executable first pass; bespoke presentation pending |
| `dragon_heavens_answer` | dragon | Heaven’s Answer | Executable first pass; bespoke presentation pending |
| `oath_oathkeepers_exchange` | oath | Oathkeeper’s Exchange | Integrated four-contact sword timeline; editable contact clips |
| `oath_silent_draw` | oath | Silent Draw | Integrated announced two-cut quickdraw, hip sheath/hilt state |
| `oath_vow_piercer` | oath | Vow-Piercer | Integrated committed thrust; existing Mikiri verified |
| `oath_wind_cleaving_oath` | oath | Wind-Cleaving Oath | Integrated marked 1.25s wind release, one projectile |
| `oath_standard_of_ruin` | oath | Standard of Ruin | Integrated final-heart three-contact polearm timeline and visible model |
| `oath_fivefold_gale` | oath | Fivefold Gale | Integrated five discrete firing gestures/shots, 0.17s intervals |
| `oath_storm_spear_verdict` | oath | Storm-Spear Verdict | Integrated marked lane; low-vitality animation/charged-steel variant |
| `oath_last_breath_reprise` | oath | Last Breath Reprise | Integrated strict <35%, once-reserved sword/polearm/delayed overhead |
| `oath_silent_draw_charged` | oath | Silent Draw — Charged Cross | Reserved special; one range decision selects crossing draw or hilt/sweep cancellation |
| `oath_parry_retort` | oath | Vow-Piercer — Parry Retort | Reserved conditional slash/hilt/thrust; 600ms thrust tell |
| `oath_mixed_standard` | oath | Standard of Ruin — Crossed Standard | Integrated ordinary five-contact sword/polearm string |
| `oath_fivefold_gale_thrust` | oath | Fivefold Gale — Pointed Oath | Reserved five-shot/thrust variant; 600ms thrust cue |
| `oath_retreating_standard` | oath | Standard of Ruin — Retreating Cleave | Integrated optional P05, collision-tested backward step |
| `oath_leaping_standard` | oath | Standard of Ruin — Leaping Standard | Integrated optional P06; range/cooldown and heal-pressure preference |
| `veil_silkstep_waltz` | veil | Silkstep Waltz | Executable first pass; bespoke presentation pending |
| `veil_ribbon_kunai` | veil | Ribbon Kunai | Executable first pass; bespoke presentation pending |
| `veil_falling_veil` | veil | Falling Veil | Executable first pass; bespoke presentation pending |
| `veil_curtain_call` | veil | Curtain Call | Executable first pass; bespoke presentation pending |
| `veil_moon_thread_sweep` | veil | Moon-Thread Sweep | Executable first pass; bespoke presentation pending |
| `twins_first_beast_fang_rush` | twins | First Beast — Fang Rush | Executable first pass; bespoke presentation pending |
| `twins_first_beast_cornered_grab` | twins | First Beast — Cornered Grab | Executable first pass; bespoke presentation pending |
| `twins_second_beast_mirror_pounce` | twins | Second Beast — Mirror Pounce | Executable first pass; bespoke presentation pending |
| `twins_second_beast_howling_sweep` | twins | Second Beast — Howling Sweep | Executable first pass; bespoke presentation pending |
| `twins_second_beast_desperate_leap` | twins | Second Beast — Desperate Leap | Executable first pass; bespoke presentation pending |
| `memory_reversal_lesson` | memory | Reversal Lesson | Executable first pass; bespoke presentation pending |
| `memory_cinder_powder` | memory | Cinder Powder | Executable first pass; bespoke presentation pending |
| `memory_lost_son_thrust` | memory | Lost-Son Thrust | Executable first pass; bespoke presentation pending |
| `memory_kite_shadow` | memory | Kite Shadow | Executable first pass; bespoke presentation pending |
| `memory_phoenix_lantern_sweep` | memory | Phoenix-Lantern Sweep | Executable first pass; bespoke presentation pending |
| `demon_cinder_fist` | demon | Cinder Fist | Executable first pass; bespoke presentation pending |
| `demon_singe_stampede` | demon | Singe Stampede | Executable first pass; bespoke presentation pending |
| `demon_ashfall_bombardment` | demon | Ashfall Bombardment | Executable first pass; bespoke presentation pending |
| `demon_cremation_leap` | demon | Cremation Leap | Executable first pass; bespoke presentation pending |
| `demon_sootfire_corridor` | demon | Sootfire Corridor | Executable first pass; bespoke presentation pending |
| `demon_final_ember_ring` | demon | Final Ember Ring | Executable first pass; bespoke presentation pending |
