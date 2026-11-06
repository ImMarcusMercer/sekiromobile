# Universal Base Characters

Quaternius **Universal Base Characters [Standard]**, extracted from the supplied
`Downloads/Universal Base Characters[Standard].zip`. License: CC0 1.0; the original
`License_Standard.txt` is included. `source_manifest.json` records source paths,
archive/file SHA-256 hashes and the three repaired texture URI aliases.

- `base_male.tscn` and `base_female.tscn` are reusable, unmodified-body scene wrappers.
- `models/` contains the supplied Godot glTF bodies, buffers and PBR textures.
- `hair/` contains the supplied static hairstyles and their textures.
- `tools/import_universal_characters.py` reproduces the extraction and URI repairs.

The pack has 65-bone body skeletons and no animation clips. At runtime,
`BaseCharacterVisual` normalizes each body to 2.4 local units, faces it forward,
and installs `BaseCharacterPose`. This skeleton modifier maps the game's existing
animation controls to the spine, two-bone arms/legs and fingers. Combat timing,
hit volumes and actor scale remain owned by `Fighter`. Menu posing and deathblow
recovery use the same bridge. Creatures retain their separate procedural models.

The katana, separate scabbard scene, flask and hairstyle use bone attachments.
Particle assets and combat effects remain independent of the body.

The supplied underwear remains part of the source body material. The initial
shinobi outfit is a separate skinned scene under `BaseCharacter/Clothing`. See
`../clothing/README.md` for the outfit files and remaining cloth polish. These bases do not complete boss-specific artwork or authored
skeletal animation requirements.
