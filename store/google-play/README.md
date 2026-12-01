# Mortal Blade — Play Console graphics

Upload these files to their matching fields:

- **App icon:** `mortal-blade-icon-512.png` — 512 × 512, 8-bit RGBA PNG, under 1 MiB.
- **Feature graphic:** `mortal-blade-feature-1024x500.png` — 1024 × 500, 8-bit RGB PNG, no alpha, under 15 MiB.

The icon exports the existing project blade/MB vector mark with a full square
background, without pre-rounded outer corners. Editable source is
`app-icon-source.svg`. The installed game's icon has not been changed.

The feature graphic is a Godot render of the actual in-game Samurai character
with the existing blade wordmark and Cinzel font. Lighting, portrait angle and
text layout are composed for this banner; it is promotional character artwork,
not a gameplay screenshot or evidence of an arena update. No generated replacement
character or external screenshot was used. The game/APK has not been modified.

Recreate from this project with:

```powershell
godot --path . --script res://tools/export_store_graphics.gd
```

The editable banner layout/camera are in that script. It isolates test profile
state, renders at double size, then saves the requested final dimensions.

## Attribution carried from the game

Suggested credit for the listing description or linked asset-credits page:

> Samurai model by 小玉耀 (Xiaoyuyao), licensed under CC BY 4.0.
> Source: https://sketchfab.com/3d-models/samurai-3876ba2ad649407a9fcdc30f9484c2aa
> License: https://creativecommons.org/licenses/by/4.0/
> Adapted for Mortal Blade: presentation ground/duplicate weapon removed,
> textures resized and character/weapon compatibility adapted; rendered and
> composed in Godot. The publisher credits Glennosaurus for the katana.
> No creator endorsement is implied.

The repository's `ASSET_LICENSES.md` records that the katana's independent
component license and the publisher's design-reference provenance remain
unverified. Preparing this render does not resolve those existing questions or
certify publication rights. Preserve the source/credit notices when distributing
these promotional files. Existing game attribution remains under Options → Asset Credits.

Format requirements checked against
[Google Play preview-asset guidance](https://support.google.com/googleplay/android-developer/answer/9866151).
