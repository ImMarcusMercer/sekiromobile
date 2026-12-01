# Painted item and Combat Art icons

Generated with the built-in imagegen tool on 2026-11-23 for Mortal Blade. These are AI-generated 2D inventory illustrations, not externally sourced game art. No existing game images were supplied as references.

## Files and integration

- Full-resolution transparent PNG originals: `art_sources/ui_icons/` (excluded from Godot import and both Android export presets).
- Runtime transparent RGBA PNGs: `assets/ui/painted_icons/`, 192 × 192 pixels, with a small transparent safety margin.
- `UIIcons.get_icon()` selects the illustrations for all four consumables and all five Combat Arts. Navigation and basic action symbols retain the existing SVGs.
- Menu illustrations display at 48px; equipment selectors and their popups use 36px icons. Combat illustrations use half the touch button width and keep text/cooldown rings visible.
- Runtime images use ordinary lossless Godot 2D texture import; nine RGBA textures require about 1.27 MiB of uncompressed pixel data before engine overhead. This is an estimate, not a phone measurement.

To regenerate runtime files from the originals:

```powershell
godot --headless --path . --script res://tools/prepare_painted_icons.gd
godot --headless --editor --path . --quit
```

Preparation only resizes/pads the originals and retains their alpha; it does not repaint them. The runtime set is deliberately small for Android GL Compatibility. Gameplay effects, prices, ownership and timing remain in the existing catalogue and gameplay code.

## Generation prompts

Verified in Godot 4.7.2 GL Compatibility on desktop: all nine textures rendered at 128px, 48px and 32px; actual Store, equipment and campaign combat screenshots were inspected. Existing Store and special-skills smoke checks passed. Phone performance and an APK export have not been tested for this update.

Actual Godot captures: [icon sizes](painted-icons/icon-sizes.png), [Store](painted-icons/store.png), [equipment](painted-icons/equipment.png), [combat controls](painted-icons/combat.png).

Each subject was generated separately using this common prompt:

Use case: stylized-concept. Asset type: square painted inventory/skill icon for original Japanese fantasy action game Mortal Blade. Single centered subject, dramatic hand-painted realistic game inventory illustration, finely crafted worn materials, strong simple silhouette readable at 48 pixels, restrained charcoal, ivory and antique-gold palette with subject-specific accent. Subject fills 78% of canvas with generous clean margins. True transparent background, no scenery, no UI frame, no letters, no text, no watermark, no borrowed game symbols. Soft warm rim lighting, crisp edges, not a photoreal photograph.

### vitality_flask

Subject: A weathered celadon-green ceramic healing flask, short round gourd body and narrow neck, dark braided neck cord and aged brass stopper. Soft jade accent, no glowing cloud.

### steadfast_charm

Subject: A small folded ivory paper protection charm tied inside an aged gold and indigo woven cloth talisman pouch, short braided cord and a single small brass bell. No lettering or pseudo-writing.

### crimson_sugar

Subject: Three faceted deep crimson sugar crystals on a small folded ochre paper wrapper, warm red translucent edges. Distinct readable crystals, not gemstones in jewelry.

### blood_oath_sugar

Subject: One dark garnet sugar crystal with a deep red diagonal fissure, resting in a blackened ivory folded paper wrapper tied with crimson thread. Small subtle ember accent.

### whirlwind

Subject: Skill emblem: a tiny original faceless swordsman silhouette delivering a horizontal circular katana cut, one bold sweeping ivory and antique gold circular brushstroke around the body; dynamic readable spiral, minimal detail.

### piercing_gale

Subject: Skill emblem: a long silver katana thrust diagonally from lower left to upper right with a concentrated narrow pale teal and ivory wind trail, aged gold guard, forceful pointed composition.

### iron_descent

Subject: Skill emblem: a silver katana plunging vertically downward, gripped by two small armored hands at top, one bold ivory downward strike trail with ochre impact fragments at bottom. Clear overhead attack silhouette.

### flowing_edge

Subject: Skill emblem: a tiny original faceless swordsman silhouette performing two alternating cuts, two distinct crossing curved ivory blade trails with restrained blue and gold edges. One katana, flowing diagonal motion.

### ash_reversal

Subject: Skill emblem: close-up two silver katana blades meeting in a strong deflect X, a small burst of copper sparks at their contact, one bold ivory reverse curve brushstroke curling behind. Restrained burnt-orange accent.

