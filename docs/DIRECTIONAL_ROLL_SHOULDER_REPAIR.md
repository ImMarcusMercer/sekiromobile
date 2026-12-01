# Directional recovery and Samurai shoulder repair

Implemented 28 November 2026. [View actual Godot shoulder comparisons and the recovery recording](shoulder_roll_evidence/index.html).

## Directional recovery

While down, hold movement and press ROLL. Input is retained as an exact world-space direction, including diagonals. Forward/backward entries use a shoulder roll with a short turn across the travel direction; left/right entries use the matching lateral roll. The model regains its original combat facing during the stand-up. These are directional shoulder rolls, not newly authored somersaults.

The existing 0.95-second recovery duration, first 0.60 seconds of travel at 3 m/s, manual recovery requirement, action lock and collision-aware movement remain. No new invulnerability or damage rule is added. Zero movement input leaves the player down. The end no longer blends a stored full-turn Euler angle into idle, which could twist the upright model again.

32 physics cases passed: Original and Samurai, eight directions and two starting headings. Travel measured approximately 1.75 m at 60 Hz, with no diagonal drift; rolling axis matched input and original combat heading returned on standing. Four directional dash commands and their roll clips also passed authoritative input and snapshot round-trips.

## Samurai arm and shoulder armor

The native clavicles retain their chest attachment and bind-space orientation. They no longer inherit incompatible aiming offsets from the other skeleton. When a grip requires extra reach, the clavicle rotates only as far as needed, within a bounded range; its joint is not translated away from the chest.

Each sode/shoulder-guard branch follows the native sleeve hinge with partial arm swing. This keeps the plate attached while allowing the raised arm to clear it. Native bone lengths, mesh weights, supplied katana, authoritative grip controls and the NPC adapter path remain intact. No replacement character asset was imported.

225 animation samples passed chest-to-clavicle attachment and plate-to-sleeve hinge checks. Overall maximum palm-target error was 0.03111 m across this broad clip suite (under the existing 0.035 m threshold); this does not claim perfect contact in every clip. The 648-sample player hand/thrust suite also passed. The real One Mind/Father counter/fall/recovery regression passed for both models, with approximately 0.00000076 m maximum sampled native grip error in that combat sequence.

## Evidence and limitations

The gallery contains matched before/after Godot full-body views, current shoulder closeups, and a 13.35-second recording showing both models recovering in eight directions. This is actual Godot 4.7.2 GL Compatibility output. MovieWriter uses fixed 60 Hz and normal-speed playback; it is not real-time Android FPS. No APK rebuild, phone benchmark, mesh self-collision guarantee or production-art approval is claimed. Cloth and rigid armor can still intersect at extreme unsampled poses.

Editable sources: `scripts/samurai_base.gd`, `scripts/fighter.gd`, `scripts/player_arsenal.gd`. Original asset/license and mesh provenance are unchanged. Backup: `builds/shoulder_roll_backup/before.zip`.

Network compatibility build is now `mortal-blade-arsenal-17`; fingerprint `b43056751c0013a1d547a29d514c50fae9dcfa7ae039e544937fa394e24a9e45`. Clients and server must use the same updated build. No online server was deployed. No commit or push was made.
