extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("bridge_skin_review")
	root.size = Vector2i(1280, 900)
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.playing = false
	var actor: Fighter = preview.actor
	actor.is_player = false
	actor.ai_style = "guardian"
	EnemyAppearance.configure(actor, "guardian")
	var adapter = load("res://labs/boss_assets/bridge_guardian/bridge_skin.gd").new()
	adapter.name = "BridgeSkinStudy"
	actor.base_character.add_child(adapter)
	adapter.setup(actor)
	print("Bridge native bones=", adapter.target.get_bone_count(), " scale=", adapter.target.global_basis.get_scale())
	print("Foot rest=", actor.visual.to_local(adapter.target.to_global(adapter.target.get_bone_global_rest(adapter.find("L_ankle_")).origin)))
	var folder := "res://docs/boss_integration_v2/evidence/bridge"
	DirAccess.make_dir_recursive_absolute(folder)
	for clip in ["idle", "walk", "dash", "block", "cross_cut", "heavy", "sweep", "thrust", "stagger", "stagger_recover", "deathblow_victim"]:
		preview.select_clip(clip)
		preview.elapsed = preview.timeline.max_value * .5
		preview.sample()
		actor.base_character.pose_driver.apply_pose()
		adapter.sync_pose()
		for view in ([0, 1, 2] if clip in ["idle", "block", "heavy"] else [1]):
			preview.set_view(view)
			for frame in range(8): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder+"/"+clip+"-"+str(view)+".png")
		print("POSE ", clip, " palm errors=", adapter.hand_errors)
		if clip == "idle":
			print("Feet posed=", actor.visual.to_local(adapter.target.to_global(adapter.target.get_bone_global_pose(adapter.find("L_ankle_")).origin)))
			for mesh in actor.base_character.get_node("BridgeGuardianSkin").find_children("*", "MeshInstance3D", true, false):
				if not mesh.visible: continue
				var baked: ArrayMesh = mesh.bake_mesh_from_current_skeleton_pose()
				var low := 1000.0
				for surface in range(baked.get_surface_count()):
					for point in baked.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]: low = minf(low, actor.visual.to_local(mesh.to_global(point)).y)
				print("Deformed mesh minY ", mesh.name, "=", low)
	preview.select_clip("block")
	preview.elapsed = .2
	preview.sample()
	actor.base_character.pose_driver.apply_pose()
	adapter.sync_pose()
	for frame in range(30): await process_frame
	preview.set_process(false)
	var hand: Vector3 = (adapter.target.to_global(adapter.target.get_bone_global_pose(adapter.find("R_hand_")).origin) + adapter.target.to_global(adapter.target.get_bone_global_pose(adapter.find("L_hand_")).origin)) * .5
	preview.camera.position = hand + Vector3(-.3,.1,-2.6)
	preview.camera.look_at(hand)
	preview.camera.fov = 46
	for child in preview.get_children():
		if child is CanvasLayer: child.hide()
	for frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"/block-close.png")
	preview.queue_free()
	await process_frame
	quit()
