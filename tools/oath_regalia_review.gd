extends SceneTree

const Fixture = preload("res://tests/oath_test_fixture.gd")
var output := "res://docs/visual_rebuild/evidence/"
func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	call_deferred("review")
func review() -> void:
	Fixture.isolate("oath_regalia")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.size = Vector2i(1440,1080)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#17212b")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#b9cbd4")
	env.environment.ambient_light_energy = .6
	CharacterSurfaceQuality.light_reflections(env.environment)
	world.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38,-32,0)
	key.light_color = Color("#ffe4be")
	key.light_energy = 1.8
	key.shadow_enabled = true
	world.add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2,3,1)
	fill.light_color = Color("#97b5d0")
	fill.light_energy = 2
	fill.omni_range = 8
	world.add_child(fill)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(10,10)
	world.add_child(floor)
	var camera := Camera3D.new()
	camera.fov = 42
	world.add_child(camera)
	camera.current = true
	var actor := Fighter.new()
	actor.ai_style = "oath"
	actor.is_player = false
	world.add_child(actor)
	actor.set_physics_process(false)
	actor.combat_locked = true
	EnemyAppearance.configure(actor,"oath")
	for candidate in [false,true]:
		if candidate: preload("res://scripts/oath_regalia.gd").apply(actor)
		for pose in ["idle","block","oath/oath_standard_of_ruin_0","oath/oath_oathkeepers_exchange_3"]:
			var anim: Animation = actor.anim_player.get_animation(pose)
			actor.get_node("OathEquipment").select_weapon("polearm" if "standard" in pose else "sword")
			actor.anim_player.play(pose)
			actor.anim_player.advance(float(anim.get_meta("impact_time",anim.length*.4)))
			actor.anim_player.pause()
			for view in range(6):
				var angles := [0.0,PI/2,-PI/2,PI,PI/4,-PI/4]
				camera.position = Vector3(sin(angles[view])*8.5,2.5,-cos(angles[view])*8.5)
				camera.look_at(Vector3(0,1.5,0))
				for n in range(8): await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(output+"oath-"+("candidate-" if candidate else "baseline-")+pose.replace("/","-")+"-"+str(view)+".png")
		if candidate:
			for mesh in actor.base_character.get_node("OathRegaliaCandidate").get_children():
				assert(mesh.skin.get_bind_count()==65)
				assert(mesh.get_node(mesh.skeleton)==actor.base_character.skeleton)
				assert(mesh.global_transform.is_finite())
	print("PASS oath regalia: actual Fighter, same-camera baseline/candidate, four poses x six views, 65-bone binding")
	quit()



