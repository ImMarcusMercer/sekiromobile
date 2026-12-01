extends SceneTree

class ReviewWorld extends Node3D:
	var player: Fighter
	var enemy: Fighter
	var camera: Camera3D
	var lock_on := true
	var deathblow_roll := 0.0

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	run.call_deferred()

func reset_pair(world: ReviewWorld, distance: float) -> void:
	for actor in [world.player,world.enemy]: actor.reset_for_practice(); actor.move_axis = Vector2.ZERO
	world.player.position = Vector3(0,.02,0); world.enemy.position = Vector3(0,.02,-distance)
	world.player.visual.rotation.y = 0; world.enemy.visual.rotation.y = PI
	world.enemy.ai_style = "training"; world.player.rng.seed = 2345; world.enemy.rng.seed = 5432

func run() -> void:
	var model := "samurai" if "--samurai" in OS.get_cmdline_user_args() else "original"
	var preset := "low" if "--low" in OS.get_cmdline_user_args() else ("medium" if "--medium" in OS.get_cmdline_user_args() else "high")
	preload("res://tests/oath_test_fixture.gd").isolate("polish_gameplay_"+model)
	GameSession.current().mode = "test"
	root.get_node("CombatSound").effects_enabled = true
	GamePreferences.current().data.camera_distance = 7.5
	GamePreferences.current().data.downloaded_boss_models = true
	GamePreferences.current().data.merge(GraphicsQuality.PRESETS[preset],true)
	GamePreferences.current().data.graphics_preset = preset
	root.get_node("Graphics").apply()
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	var world := ReviewWorld.new(); root.add_child(world)
	var arena := ArenaBuilder.new(); world.add_child(arena); arena.build(0)
	world.player = Fighter.new(); world.player.is_player = true; world.player.use_profile_character = false; world.player.base_character_model = model
	world.enemy = Fighter.new(); world.enemy.set_meta("boss_model_role","dusk_father")
	world.add_child(world.player); world.add_child(world.enemy)
	world.player.opponent = world.enemy; world.enemy.opponent = world.player
	EnemyAppearance.configure(world.enemy,"father"); reset_pair(world,3.0)
	world.camera = Camera3D.new(); world.camera.fov = 60; world.add_child(world.camera)
	var layer := CanvasLayer.new(); root.add_child(layer)
	var text := Label.new(); text.position = Vector2(24,18); text.add_theme_font_size_override("font_size",24); text.add_theme_color_override("font_outline_color",Color.BLACK); text.add_theme_constant_override("outline_size",5); layer.add_child(text)
	var segment := "locomotion / turning / foot planting"
	var shots := [125,143,193,273,349,419,566,580,690,722]
	var out := "res://docs/combat_polish_evidence/gameplay/"
	DirAccess.make_dir_recursive_absolute(out)
	for frame in range(780):
		await physics_frame
		var p := world.player; var e := world.enemy
		p.move_axis = Vector2(.45,0) if frame < 30 else (Vector2(-.45,0) if frame < 60 else (Vector2(0,-.35) if frame<90 else Vector2.ZERO))
		if frame == 100: reset_pair(world,2.2); segment = "ordinary sword combination / full-body recovery"
		if frame in [120,170]: p.command("light_down")
		if frame in [124,174]: p.command("light_up")
		if frame == 230: p.command("heavy")
		if frame == 310: reset_pair(world,1.8); p.begin_guard(); segment = "normal block then perfect deflection / existing combat audio"
		if frame in [330,400]: e.start_attack("light")
		if frame == 410: p.end_guard(); p.begin_guard()
		if frame == 470: reset_pair(world,1.0); segment = "two jump inputs / dodge = 0 posture / head stomp = 90 posture"
		if frame == 500: e.start_attack("sweep")
		if frame in [540,560]: p.request_jump()
		if frame == 555: assert(e.posture == 0 and e.attack_left > 0,"First jump must not punish or interrupt")
		if frame == 562: assert(e.posture == 90 and p.velocity.y > Fighter.JUMP_SPEED,"Second jump must stomp once and rebound higher")
		if frame == 645: reset_pair(world,2.2); segment = "charged thrust / preserved torso clearance with authored footwork"
		if frame == 660: p.command("light_down")
		if frame == 705: p.command("light_up")
		text.text = model+" / "+preset.to_upper()+" / "+segment+"\nHP %.0f    Enemy posture %.0f    %.2fs"%[p.hp,e.posture,frame/60.0]
		CombatCamera.update(world,0.0 if frame==0 else 1.0/60)
		if frame in shots:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out+model+("-"+preset if preset!="high" else "")+"-%04d.png"%frame)
	print("PASS gameplay camera / actual Fighter physics and commands / two jump inputs = 0 then 90 posture / ",model)
	quit()
