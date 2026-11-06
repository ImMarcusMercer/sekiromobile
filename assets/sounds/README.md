# Project audio

## Integrated combat effects
`sfx/` contains 22 PCM WAV effects extracted from the installed Sekiro game's `sound/main.fsb`. That bank was located in `Data1.bdt` and selectively copied into `source_banks/`, alongside its FEV event metadata. Installed game archives and executables were opened read-only and were not patched.

The `CombatSound` autoload routes the WAV effects in `sfx/` to an SFX bus with a -1 dB limiter, cycles variants, caps concurrent voices at 12, prioritizes counters/finishers over sword whooshes, and stops effects on reset. Music has a separate, quieter Music bus.

| Gameplay event | Sound |
| --- | --- |
| Slash / heavy swing | Katana and sword whoosh variants, timed just before impact |
| Thrust | Stab whoosh and a distinct hit sound |
| Dash | Cloth / dodge movement |
| Guarded impact | Sword-on-sword variants |
| Deflect | Four deflect variants |
| Mikiri | Two counter variants |
| Full posture | Posture-break cue |
| Enemy thrust startup | Perilous warning, pitched down |
| Deathblow impact | Finisher cue at the 0.9-second impact marker |
| Player elimination | Death voice |

See `sfx/sources.json` for each original sample name, zero-based bank index, one-based decoder stream, duration, and SHA-256. Converted with vgmstream r2168. These are effects from the supplied installation, rather than synthesized substitutes.

## Bank copies retained for reference
The 14 original `sm*.fsb` music/shared-bank copies remain here. `inventory.json` records their copy hashes. Godot does not load the raw FSB banks.

## Theme playback
The latest user request enables themes. `music/` contains three streaming Vorbis OGG conversions from existing project bank copies: `smain.fsb` stream 4 (`m000000001`, menu/title), `sm10.fsb` stream 8 (`m100000000`, duels), and `sm11.fsb` stream 14 (`m110000000`, bosses). `ThemeSound` selects the context and repeats a completed track. Source banks are unchanged, and the installed game is not accessed by this conversion.

Options includes **Sound > Enable Sound**, default ON, affecting both music and effects. The separate effects mute/volume remain available. The saved setting survives restarts. `music/sources.json` records stream names, durations and SHA-256; `tools/extract_theme_music.py` documents conversion via vgmstream and libsndfile. These extracted game tracks are local-prototype assets; release replacements remain on the checklist.

## Verification
Run `godot --headless --path . --script res://tests/audio_smoke.gd`. It checks event playback, nonzero audio samples on the SFX bus, deathblow timing, effects-only resource paths, reset cleanup, and bounded voice count.

Format references:
- https://github.com/JKAnderson/UXM (archive layout and public archive metadata)
- https://github.com/soulsmods/SoulsFormats (BHD5 parsing)
- https://github.com/vgmstream/vgmstream (audio decoding)
- https://github.com/jessebro/Sekiro-Audio-Modding/blob/main/Sound%20listing (combat cue indices)
