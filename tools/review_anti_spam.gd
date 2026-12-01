extends SceneTree

var phase := "before"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("phase="): phase = arg.trim_prefix("phase=")
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("anti_spam_movie_"+phase)
	GameSession.current().mode = "test"; GamePreferences.current().data.downloaded_boss_models = true
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	var world := Node3D.new(); root.add_child(world)
	var arena := ArenaBuilder.new(); world.add_child(arena); arena.build(0)
	var player := Fighter.new(); player.is_player = true; player.use_profile_character = false; player.base_character_model = "samurai"
	player.combatant_state = CombatantState.private_practice("review",1,["","",""],["vitality_flask",""])
	var enemy := Fighter.new(); enemy.set_meta("boss_model_role","dusk_father")
	world.add_child(player); world.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	EnemyAppearance.configure(enemy,"father")
	var camera := Camera3D.new(); camera.fov = 48; world.add_child(camera)
	var layer := CanvasLayer.new(); root.add_child(layer)
	var hud := Control.new(); layer.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blood := preload("res://scripts/screen_blood.gd").new(); hud.add_child(blood); blood.bind(player)
	var label := Label.new(); hud.add_child(label); label.position = Vector2(20,18); label.add_theme_font_size_override("font_size",23); label.add_theme_color_override("font_outline_color",Color.BLACK); label.add_theme_constant_override("outline_size",5)
	var pilot: RefCounted
	var hit_totals := [0.0,0.0]
	player.damage_received.connect(func(amount):hit_totals[0]+=amount)
	enemy.damage_received.connect(func(amount):hit_totals[1]+=amount)
	for frame in range(1800):
		await physics_frame
		if frame%900==0:
			for actor in [player,enemy]: actor.reset_for_practice(); actor.rng.seed = 5111
			enemy.ai_style = "father"
			player.position = Vector3(0,.01,1.1); enemy.position = Vector3(0,.01,-1.1)
			player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
			pilot = preload("res://tests/combat_behavior_pilot.gd").new(); pilot.actor = player; pilot.behavior = "spam" if frame==0 else "balanced"; pilot.rng.seed = 7111
			hit_totals[0] = 0; hit_totals[1] = 0; blood.bind(player)
		pilot.tick(1.0/60)
		var center := (player.position+enemy.position)*.5
		camera.position = center+Vector3(-7,4.4,6); camera.look_at(center+Vector3.UP*.85)
		label.text = "Dusk Father / %s AI / %s inputs / %.1fs\nHP %.0f | enemy %.0f   Damage received %.0f / dealt %.0f"%[phase,pilot.behavior,(frame%900)/60.0,player.hp,enemy.hp,hit_totals[0],hit_totals[1]]
		if frame in [420,720,1320,1620]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/anti_spam_evidence/%s-%04d.png"%[phase,frame])
	print("PASS actual Dusk Father GL gameplay capture, identical seeds and equipment for spam and balanced policies: ",phase)
	pilot.actor = null; pilot = null
	world.queue_free(); layer.queue_free()
	await process_frame; await process_frame
	quit()
