extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("runtime_model_review")
	GamePreferences.current().data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(960,720)
	var world := Node3D.new()
	root.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38,-30,0)
	light.shadow_enabled = true
	world.add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("343d49")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = .6
	world.add_child(environment)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20,20)
	floor_.mesh = plane
	world.add_child(floor_)
	var camera := Camera3D.new()
	camera.fov = 40
	world.add_child(camera)
	var cases := [["gate_warden","warden","warden_orc"],["gate_warden","warden","warden_giant"],["storm_heir","storm","storm"],["hall_of_echoes","illusion","illusion"],["marsh_colossus","colossus","colossus"],["mist_sentinel","mist","mist"],["dusk_father","father","father"],["bridge_guardian","guardian","guardian"],["sky_dragon","dragon","dragon"],["veil_dancer","veil","veil"],["twin_beasts","hound","wolf_one"],["ash_demon","demon","demon"]]
	var folder := "res://docs/boss_integration_runtime/evidence"
	DirAccess.make_dir_recursive_absolute(folder)
	for entry in cases:
		var filters := OS.get_cmdline_user_args()
		if not filters.is_empty() and entry[2] not in str(filters[0]).split(","): continue
		GamePreferences.current().data.warden_model = "giant" if entry[2] == "warden_giant" else "orc"
		var actor := Fighter.new()
		actor.ai_style = entry[1]
		actor.set_meta("boss_model_role",entry[0])
		actor.set_meta("regenerate_creature_clips",true)
		if entry[2] == "wolf_two": actor.set_meta("beast_wave",1)
		world.add_child(actor)
		actor.set_physics_process(false)
		actor.visual.scale = Vector3.ONE*1.1
		EnemyAppearance.configure(actor,actor.ai_style)
		var adapter = actor.base_character.get_node("ImportedBossSkin")
		if entry[2] in ["wolf_one","wolf_two"]:
			ResourceSaver.save(adapter.animator.get_animation_library("original"),"res://assets/characters/boss_models/"+entry[2]+"/original_motion.tres")
		for clip in ["idle","block","heavy","stagger","deathblow_victim"]:
			actor.guarding = clip == "block"
			actor.attack_left = 1 if clip == "heavy" else 0
			actor.attack_impact_left = .15 if clip == "heavy" else -1
			actor.stagger_left = 1 if clip == "stagger" else 0
			actor.anim_player.play(clip)
			actor.anim_player.pause()
			actor.anim_player.seek(actor.anim_player.get_animation(clip).length*.5,true)
			var distance := 8.0 if entry[2] in ["colossus","dragon"] else 6.0
			camera.position = Vector3(0,2,-distance)
			camera.look_at(Vector3(0,1.4,0))
			for frame in range(12): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder+"/"+entry[2]+"-"+clip+".png")
		print("CAPTURED ",entry[2])
		actor.queue_free()
		await process_frame
	world.queue_free()
	await process_frame
	quit()
