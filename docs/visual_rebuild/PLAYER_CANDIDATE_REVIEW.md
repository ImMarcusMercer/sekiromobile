# Player garment construction review

This is a bounded correction to the existing Iron Reed candidate, **not approval
of Phase B or a completed production character replacement**.

Changes in `tools/build_player_coat.py` cut actual armholes into the torso shell,
reduce its inflated upper-chest width and add longitudinal folds and slightly
more flare to the four independently weighted skirt panels. Editable male/female
Blender sources and skinned GLBs were regenerated. Garment triangles per variant
decreased from 11,484 to 11,436; seven surfaces and the existing 65-joint contract
remain. No combat code, animation timing, skeleton or default outfit was changed.

The previous builder and editable sources are recoverable under
`art_source/visual_rebuild/iron_reed_before/`. Previous engine PNGs are preserved
in `evidence/player-before/`. Current same-camera inspection PNGs are in
`evidence/player-after/`; these are rendered by Godot, not generated concept art.

Validation used Godot 4.7.2 GL Compatibility on Intel Iris Xe:

```powershell
godot --path . --script tools/armor_review.gd -- --rebuild --motion
godot --path . --script tools/armor_review.gd -- --female --rebuild --motion
```

Both commands exited zero with no script/render errors. Each verified three
named garment modules, normalized skin weights and both shoulder attachments,
captured nine combat poses and three rear views, and played block, light, heavy,
walk and jump clips at quarter and full speed. Playback exercises the existing
animation/pose bridge; it does not demonstrate cinematic quality, grounded
locomotion or interrupted live combat. Logs are retained under
`art_source/visual_rebuild/iron_reed_review_{male,female}.log`.

The finished-character visual gate remains **failed**. Actual images still show
angular collar/shoulder transitions, flat material regions, skirt overlap and an
unrefined underlying face/hair. The female raised guard also needs cuff/hand
clearance work. Armhole construction alone does not meet the requested art bar.
Keep this candidate opt-in and do not begin large environment production on the
assumption that the hero milestone is approved.

A feasible next production step is to hand-author a sculpt and garment pattern
around the existing rest rig, retopologize the shoulders/elbows/hips, fit sleeve
caps and gussets, paint corrective weights under raised guard and extreme
strides, bake a complete skin/cloth/leather material set, then repeat front,
back, side and gameplay-distance motion review. Retain timing and contact data.
No Android performance or professional animation approval is claimed here.
