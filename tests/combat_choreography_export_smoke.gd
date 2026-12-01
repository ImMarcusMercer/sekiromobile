extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("combat_choreography_export")
	var document := GLTFDocument.new(); var state := GLTFState.new()
	assert(document.append_from_file(ProjectSettings.globalize_path("res://asset_staging/combat_polish/combat_choreography_preview.glb"),state) == OK)
	var scene := document.generate_scene(state); root.add_child(scene)
	var skeleton: Skeleton3D = scene.find_children("*","Skeleton3D",true,false)[0]
	assert(skeleton.get_bone_count() == 65)
	var player: AnimationPlayer = scene.find_children("*","AnimationPlayer",true,false)[0]
	var clips := 0; var samples := 0
	for name_ in player.get_animation_list():
		if name_ == "RESET": continue
		assert("65bone_preview" in name_ and not "controls" in name_)
		clips += 1
		player.play(name_); player.advance(0)
		for frame in range(9):
			player.seek(player.current_animation_length*frame/8.0,true)
			for bone in range(skeleton.get_bone_count()): assert(skeleton.get_bone_global_pose(bone).is_finite())
			samples += 1
	assert(clips == 13 and samples == 117)
	for clip in CombatChoreography.LIBRARY.get_animation_list():
		var animation := CombatChoreography.LIBRARY.get_animation(clip)
		for track in range(animation.get_track_count()): assert(animation.track_get_type(track)==Animation.TYPE_VALUE)
	print("PASS staged Blender GLB imports into Godot: 65 bones, 13 real baked clips, 117 finite deformation samples; runtime library has no method/damage tracks")
	quit()
