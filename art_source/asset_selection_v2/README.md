# Asset discovery V2 isolated lab

Research only. No game integration or production approval.
See ASSET_SELECTION_V2.md and ASSET_TECHNICAL_REPORT.md at the ZIP root.
Original downloads/rigged licenses/creator manifests: originals/.
The test project contains copies under godot_lab/models/; source originals stay unchanged.

Run from the project root:
  godot --headless --path art_source/asset_selection_v2/godot_lab --editor --import --quit
  godot --path art_source/asset_selection_v2/godot_lab --script review.gd

Godot 4.7.2 GL Compatibility was tested. No engine plugins needed. For the optional
Python image-inspection script Pillow is needed; Blender 4.2.3 was used for the
optional reduction study. No new dependencies were installed in this session.
The bundled .blend originals were not opened; tests imported the GLB originals.
The gallery is docs/asset_selection_v2/gallery.html and works locally.
