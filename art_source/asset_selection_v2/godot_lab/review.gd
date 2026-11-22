extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func capture(path: String) -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/" + path + ".png")

func review() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("283441")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b9c9d4")
	env.environment.ambient_light_energy = .5
	world.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -35, 0)
	key.light_energy = 1.4
	key.shadow_enabled = true
	world.add_child(key)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.5
	world.add_child(camera)
	camera.current = true
	var reports: Array = []
	for file in ["ninja-rigged", "samurai-rigged", "japanese-house", "japanese-bridge", "ninja-rigged-reduced", "samurai-rigged-reduced"]:
		var model := load("res://models/" + file + ".glb").instantiate() as Node3D
		world.add_child(model)
		var bounds := AABB()
		var first := true
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		for mesh in meshes:
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
		assert(not first and bounds.size.is_finite())
		var factor := 2.5 / maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		# Imported skin matrices can cancel a mesh-node centimetre scale. Static
		# mesh AABBs do not describe those posed vertices; preserve rigged units.
		if "rigged" in file: factor = 1.0
		model.scale *= factor
		model.position = -bounds.get_center() * factor + Vector3(0, 1.3, 0)
		if "rigged" in file: model.position = Vector3(0, .4, 0)
		camera.size = 3.5
		for view in range(6):
			var angle: float = [0.0, PI, PI/2, -PI/2, PI/4, -PI/4][view]
			camera.position = Vector3(sin(angle)*6, 2.2, cos(angle)*6)
			camera.look_at(Vector3(0, 1.3, 0))
			await capture(file + "-view-" + str(view))
		if "rigged" in file:
			camera.size = .7
			camera.position = Vector3(.3, 2.0, 3)
			camera.look_at(Vector3(0, 1.95, 0))
			await capture(file + "-face-close")
			camera.size = 1.0
			camera.position = Vector3(1.8, 1.25, 2.0)
			camera.look_at(Vector3(.3, 1.25, 0))
			await capture(file + "-hands-close")
		var rigs: Array = []
		for rig in model.find_children("*", "Skeleton3D", true, false):
			var names: Array = []
			for bone in range(rig.get_bone_count()): names.append(rig.get_bone_name(bone))
			rigs.append(names)
		var animations: Array = []
		for player in model.find_children("*", "AnimationPlayer", true, false):
			for clip in player.get_animation_list():
				if clip == "RESET": continue
				var animation: Animation = player.get_animation(clip)
				player.play(clip)
				player.advance(0)
				var baseline: Array = []
				for rig in model.find_children("*", "Skeleton3D", true, false):
					for bone in range(rig.get_bone_count()): baseline.append(rig.get_bone_pose(bone))
				var before := 0
				var changed := 0
				camera.size = 3.5
				camera.position = Vector3(4, 2.1, 4)
				camera.look_at(Vector3(0, 1.3, 0))
				for sample in range(2):
					player.seek(animation.length * (.25 + sample * .4), true)
					player.pause()
					await capture(file + "-" + str(clip).replace("/", "-") + "-" + str(sample))
				for rig in model.find_children("*", "Skeleton3D", true, false):
					for bone in range(rig.get_bone_count()):
						var pose: Transform3D = rig.get_bone_pose(bone)
						assert(pose.is_finite())
						if not pose.is_equal_approx(baseline[before]): changed += 1
						before += 1
				animations.append({"name": clip, "seconds": animation.length, "changed_bones": changed})
				player.play(clip)
				for frame in range(60): await process_frame
				player.stop()
		reports.append({"asset": file, "mesh_nodes": meshes.size(), "source_bounds": str(bounds), "rigs": rigs, "animations": animations,
			"draw_calls_last_frame": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitives_last_frame": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
		model.queue_free()
		await process_frame
	var output := FileAccess.open("res://evidence/godot_report.json", FileAccess.WRITE)
	output.store_string(JSON.stringify({"renderer": RenderingServer.get_current_rendering_method(), "device": RenderingServer.get_video_adapter_name(), "engine": Engine.get_version_info().string, "assets": reports, "scope": "Isolated asset import, six views and clip playback. No campaign, retargeting or Android performance approval."}, "\t"))
	output.close()
	world.queue_free()
	await process_frame
	print("PASS isolated asset lab: six source/study assets, six views each, actual imported skeleton/animation sampling")
	quit()
