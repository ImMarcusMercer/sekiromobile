extends SceneTree

const OUT := "res://docs/combat_followup_evidence/"
var player: Fighter
var father: Fighter

func _initialize() -> void:
	create_timer(180).timeout.connect(func(): quit(1))
	run.call_deferred()

func reset_pair() -> void:
	for actor in [player,father]:
		actor.reset_for_practice()
		actor.ai_clock = 999
		actor.set_physics_process(false)
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.position = Vector3(0,.01,0); father.position = Vector3(0,.01,-5)
	player.visual.rotation.y = 0; father.visual.rotation.y = PI
	player.focus = 100
	father.ai_style = "training"

func run() -> void:
	var model := "samurai" if "--samurai" in OS.get_cmdline_user_args() else "original"
	preload("res://tests/oath_test_fixture.gd").isolate("reference_review_"+model)
	root.get_node("CombatSound").effects_enabled = false
	GamePreferences.current().data.advanced_enemy_ai = false
	GamePreferences.current().data.downloaded_boss_models = true
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	var world := Node3D.new(); root.add_child(world)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("192631")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b9cee1"); env.environment.ambient_light_energy = .65
	world.add_child(env)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-40,-25,0); light.light_energy = 1.9; light.shadow_enabled = true; world.add_child(light)
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var col := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(30,1,30); col.shape = box; floor_.add_child(col)
	var mesh := MeshInstance3D.new(); var floor_mesh := BoxMesh.new(); floor_mesh.size = box.size; mesh.mesh = floor_mesh
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color("45535b"); mat.roughness = .9; mesh.material_override = mat; floor_.add_child(mesh); world.add_child(floor_)
	player = Fighter.new(); player.is_player = true; player.use_profile_character = false; player.base_character_model = model
	father = Fighter.new(); father.set_meta("boss_model_role","dusk_father")
	world.add_child(player); world.add_child(father)
	player.opponent = father; father.opponent = player
	EnemyAppearance.configure(father,"father")
	assert(father.get_meta("imported_model_role","") == "father", "Review must show the live Dusk Father model")
	reset_pair()
	var camera := Camera3D.new(); camera.fov = 45; world.add_child(camera)
	var layer := CanvasLayer.new(); root.add_child(layer)
	var caption := Label.new(); caption.position = Vector2(25,20); caption.add_theme_font_size_override("font_size",25); layer.add_child(caption)
	caption.add_theme_color_override("font_outline_color",Color.BLACK); caption.add_theme_constant_override("outline_size",5)
	var session := GameSession.current(); session.mode = "test"
	for frame in range(1290):
		await physics_frame
		if frame == 0:
			player.base_character.pose_driver.guard_side_override = 1; player.begin_guard()
			caption.text = model+" / raised right guard, blade up-left"
		if frame == 100:
			player.base_character.pose_driver.guard_side_override = -1
			caption.text = model+" / left guard, blade up-right"
		if frame == 210: player.end_guard()
		if frame == 260:
			reset_pair(); session.art_slots = ["one_mind","",""]; assert(player.use_art(0))
			caption.text = model+" / One Mind: compact draw stance, slow movement"
		player.move_axis = Vector2(.35,0) if frame in range(280,320) else Vector2.ZERO
		if frame == 340:
			assert(player.command("art_release",{"slot":0}))
			caption.text = model+" / dash + upward draw, 1.3s pause, rapid cuts"
		if frame == 480:
			player.command("light_down"); caption.text = model+" / buffered sideways finisher"
		if frame == 570:
			reset_pair(); session.art_slots = ["mortal_draw","",""]; assert(player.use_art(0))
			caption.text = model+" / Mortal Draw: 50 focus / two projected cuts / 6.5m reach"
		if frame == 730: reset_pair()
		if frame == 780:
			father.ai_style = "father"
			assert(father.move_sequence.begin("father_dragon_flash"))
			caption.text = "Dusk Father / Dragon Flash: diagonal downward slash, then two wind shockwaves"
		if frame in [1040,1150]:
			reset_pair(); father.position = Vector3(0,.01,-1.4)
			caption.text = "Sweep / clear low wind-up ring and larger jumping counter radius"
		if frame in [1080,1180]: father.start_attack("sweep")
		if frame in [1090,1190]: player.command("jump")
		if frame in [1100,1200]:
			player.command("jump"); assert(player.head_stomp_armed); caption.text = "Successful sweep jump counter / second head stomp available"
		if frame in [1108,1208]:
			player.move_axis = Vector2.RIGHT if frame==1108 else Vector2.ZERO
			assert(player.command("jump") and not player.head_stomp_armed)
			caption.text = "Head stomp / joystick escape" if frame==1108 else "Head stomp / neutral stick drops straight down"
		player.anim_player.advance(1.0/60); father.anim_player.advance(1.0/60)
		player.simulate_step(1.0/60)
		# No independent AI decision during the presentation sequence.
		father.simulate_step(1.0/60)
		if frame >= 1040:
			camera.position = Vector3(-6.2,4.0,3.5); camera.look_at(Vector3(0,1.4+player.position.y*.5,-.8))
		elif frame in range(570,730):
			camera.position = Vector3(-6.5,3.6,-1.3); camera.look_at(Vector3(0,1.4,-2.5))
		elif frame < 780:
			camera.position = Vector3(-4.3,2.6,-4.5); camera.look_at(player.position+Vector3(0,1.35,-.15))
		else:
			camera.position = Vector3(-5.8,3.5,-1.7); camera.look_at(Vector3(0,1.3,-2.5))
		if frame in [60,160,300,361,452,484,610,647,830,839,854,878,1085,1104,1112,1209]:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(OUT+model+"-%04d.png"%frame) == OK)
	print("PASS actual Godot GL Compatibility reference combat recording / ",model," / 21.5s at 60 simulation Hz; not a device benchmark")
	quit()
