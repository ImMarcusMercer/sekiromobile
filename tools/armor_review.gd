extends SceneTree

# Reproducible rendered evidence, using actual Fighter and shared rig integration.
# No combat state or save changes; requires a rendering display (not --headless).
var output := "res://docs/art_overhaul/evidence/"
var variant := "male"

func _initialize() -> void:
	call_deferred("review")

func capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output + label + ".png")

func review() -> void:
	if "--female" in OS.get_cmdline_user_args(): variant = "female"
	if "--rebuild" in OS.get_cmdline_user_args(): output = "res://docs/visual_rebuild/evidence/player-after/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.size = Vector2i(1280, 900)
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("202a34")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("b6cbd9")
	environment.environment.ambient_light_energy = 0.65
	CharacterSurfaceQuality.light_reflections(environment.environment)
	world.add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -30, 0)
	key.light_energy = 1.8
	world.add_child(key)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	var module := load("res://assets/characters/equipment/iron_reed/shoulder_armor.glb").instantiate() as Node3D
	world.add_child(module)
	camera.position = Vector3(.65, 1.9, .5)
	camera.look_at(Vector3(.33, 1.5, -.045))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .46
	await create_timer(.4).timeout
	await capture("armor-detail")
	module.queue_free()
	await process_frame
	var actor := Fighter.new()
	actor.is_player = true
	actor.character_variant = variant
	actor.set_meta("preview_iron_reed_armor", true)
	actor.set_meta("preview_iron_reed_coat", true)
	world.add_child(actor)
	actor.set_physics_process(false)
	for label in ["IronReedTravelCoat", "IronReedTrousers", "IronReedFootwear"]:
		var module_mesh := actor.base_character.find_child(label, true, false) as MeshInstance3D
		assert(module_mesh != null and module_mesh.skin.get_bind_count() == 65)
		assert(module_mesh.get_node(module_mesh.skeleton) == actor.base_character.skeleton)
		for surface in range(module_mesh.mesh.get_surface_count()):
			var arrays := module_mesh.mesh.surface_get_arrays(surface)
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			for offset in range(0, weights.size(), 4):
				var total := weights[offset] + weights[offset+1] + weights[offset+2] + weights[offset+3]
				assert(absf(total - 1.0) < .002, "Garment weights must be normalized")
	var rig := actor.base_character.skeleton
	var mounts := rig.find_children("IronReedShoulder*", "BoneAttachment3D", false, false)
	assert(mounts.size() == 2, "Both armor modules must be attached to the shared rig")
	for mount in mounts:
		assert(mount.bone_name in ["upperarm_l", "upperarm_r"])
		assert(mount.get_child_count() == 1)
	camera.position = Vector3(3.4, 2.3, -4.5)
	camera.look_at(Vector3(0, 1.15, 0))
	camera.size = 3.0
	for clip in ["idle", "block", "light", "heavy", "stagger", "walk", "dash", "jump", "deathblow"]:
		actor.velocity = Vector3(0, 0, -Fighter.MOVE_SPEED) if clip == "walk" else Vector3.ZERO
		if "--motion" in OS.get_cmdline_user_args() and clip in ["block", "light", "heavy", "walk", "jump"]:
			for speed in [.25, 1.0]:
				actor.anim_player.play(clip)
				actor.anim_player.seek(0, true)
				actor.anim_player.pause()
				var time := 0.0
				var animation := actor.anim_player.get_animation(clip)
				while time < animation.length:
					time = minf(time + actor.get_process_delta_time() * speed, animation.length)
					actor.anim_player.seek(time, true)
					await process_frame
		actor.anim_player.play(clip)
		actor.anim_player.advance(actor.anim_player.get_animation(clip).length * .45)
		actor.anim_player.pause()
		await create_timer(.35).timeout
		for mount in mounts:
			assert(mount.get_child(0).global_transform.is_finite())
		await capture(("female-" if variant == "female" else "character-") + clip)
		if clip in ["idle", "block", "heavy"]:
			camera.position = Vector3(-3.4, 2.3, 4.5)
			camera.look_at(Vector3(0, 1.15, 0))
			await capture(variant + "-back-" + clip)
			camera.position = Vector3(3.4, 2.3, -4.5)
			camera.look_at(Vector3(0, 1.15, 0))
	print("PASS: ", variant, " garment named skin, normalized weights, shoulder mounts, nine rendered poses and three rear views")
	quit()
