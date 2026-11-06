# Separate clothing assets

The first default outfit is in `shinobi/`: `shinobi_male.tscn` and
`shinobi_female.tscn`, each referencing its own `*_outfit.res` mesh and `*_skin.tres`.
Eight named garment surfaces cover the ochre coat, sleeves, dark trousers, sash,
scarf, forearm wraps, boots and split coat tails. `topknot.tscn` is an independent
head accessory. Player colors and tied dark hair evoke Wolf's layered shinobi look;
enemies have different coat tints.

`tools/build_shinobi_outfit.gd` rebuilds fitted garment geometry from the CC0
Quaternius base body's skin weights, adds separately authored split coat panels,
straightens garment hems and saves independent resources for both variants. The
source license remains in `../universal_base/License_Standard.txt`. Bodies and
textures remain independent of these outfit files.

At runtime the outfit lives under `BaseCharacter/Clothing`, binds to the existing
65-bone Skeleton3D, and follows the same poses as the body. It has no second
animation skeleton. `BaseCharacterVisual.set_coat_tint()` duplicates per-instance
materials so enemies do not recolor the player's outfit. Katana, scabbard, flask
and particle resources stay independent.

The enhancement pass adds smoother tailored coat/sleeve geometry, denser folded
split tails, cloth normal detail and separate `*_underrobe.res` skinned inner
layers to keep the supplied body covered under shoulder motion.
`shinobi/layered_details.tscn` and its script add bone-attached overlapping lapels,
shoulder panels, ribbed bracers/greaves, waist cords, pouches and two hanging sash
ends. The ends have restrained procedural secondary motion. Coat and trousers
have small authored folds and a looser silhouette. Both body variants are rebuilt
by the same tool; the original body, hair, katana and particle assets are retained.

These outfits use skeletal deformation and procedural secondary motion, rather
than a cloth physics solver. Body meshes remain the supplied CC0 Quaternius
assets; these garment resources are generated separately and can be replaced
without modifying the body or combat logic.
