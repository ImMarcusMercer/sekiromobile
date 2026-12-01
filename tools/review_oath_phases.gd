extends SceneTree

const OUT := "res://docs/boss_pressure_evidence/"
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("reference_phase_movie")
	GamePreferences.current().data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(960,540); root.content_scale_size = root.size
	var world := Node3D.new(); root.add_child(world)
	var arena := ArenaBuilder.new(); world.add_child(arena); arena.build(0)
	var player := Fighter.new(); player.is_player = true; player.use_profile_character = false; player.base_character_model = "samurai"
	var enemy := Fighter.new(); enemy.ai_style = "oath"; enemy.set_meta("boss_model_role","last_oath")
	world.add_child(player); world.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	EnemyAppearance.configure(enemy,"oath")
	for actor in [player,enemy]:
		actor.set_physics_process(false)
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.position = Vector3(0,.01,1.4); enemy.position = Vector3(0,.01,-1.4)
	player.visual.rotation.y = 0; enemy.visual.rotation.y = PI
	enemy.ai_clock = 999; player.begin_guard()
	var camera := Camera3D.new(); camera.fov = 44; world.add_child(camera)
	var layer := CanvasLayer.new(); root.add_child(layer)
	var caption := Label.new(); layer.add_child(caption); caption.position = Vector2(18,12)
	caption.add_theme_font_size_override("font_size",20); caption.add_theme_color_override("font_outline_color",Color.BLACK); caption.add_theme_constant_override("outline_size",5)
	for frame in range(780):
		await physics_frame
		if frame==30: enemy.lose_heart()
		if frame==160:
			enemy.clear_actions(); enemy.reaction_left = 0
			assert(enemy.move_sequence.begin("oath_mixed_standard"))
		if frame==380: enemy.lose_heart()
		if frame==520:
			enemy.clear_actions(); enemy.reaction_left = 0; enemy.ai_attack_step = 5; enemy.move_sequence.special_ticket = 5
			player.position = Vector3(0,.01,2.5); enemy.position = Vector3(0,.01,-2.5)
			assert(enemy.hp==enemy.health_cap() and enemy.move_sequence.begin("oath_storm_spear_verdict"))
		player.simulate_step(1.0/60); enemy.simulate_step(1.0/60)
		player.anim_player.advance(1.0/60); enemy.anim_player.advance(1.0/60)
		var center := (player.position+enemy.position)*.5
		camera.position = center+Vector3(-5.7,3.4,5.0); camera.look_at(center+Vector3.UP*1.15)
		caption.text = "Last Oath / actual heart transitions / life %d\n%s / HP %.0f / %.1fs"%[BossMovesets.encounter_phase(enemy),"SWORD" if enemy.hearts==3 else ("MIXED WEAPONS" if enemy.hearts==2 else "STORM ELIGIBLE AT FULL HEALTH"),enemy.hp,frame/60.0]
		if frame in [20,75,205,425,580,635]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT+"phase-%d.png"%frame)
	var output := FileAccess.open(OUT+"phase-capture.json",FileAccess.WRITE); output.store_string(JSON.stringify(enemy.journal.events,"\t")); output.close()
	assert(enemy.journal.events.filter(func(e):return e.action=="boss_phase").size()==2)
	print("PASS actual heart transitions and full-health final-life lightning shown; scripted demonstration, not an AI balance trial")
	player.opponent = null; enemy.opponent = null; world.queue_free(); layer.queue_free()
	await process_frame; await process_frame
	quit()
