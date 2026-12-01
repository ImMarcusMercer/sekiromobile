extends SceneTree

# Matched fixed-step GL evidence, not an Android performance benchmark.
var phase := "after"
const OUT := "res://docs/boss_pressure_evidence/"
func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("phase="): phase = argument.trim_prefix("phase=")
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("boss_pressure_movie_"+phase)
	GameSession.current().mode = "test"
	GamePreferences.current().data.advanced_enemy_ai = true
	GamePreferences.current().data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(960,540); root.content_scale_size = root.size
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new(); root.add_child(world)
	var arena := ArenaBuilder.new(); world.add_child(arena); arena.build(0)
	var camera := Camera3D.new(); camera.fov = 48; world.add_child(camera)
	var layer := CanvasLayer.new(); root.add_child(layer)
	var caption := Label.new(); layer.add_child(caption); caption.position = Vector2(18,12)
	caption.add_theme_font_size_override("font_size",19)
	caption.add_theme_color_override("font_outline_color",Color.BLACK); caption.add_theme_constant_override("outline_size",5)
	var player := Fighter.new(); player.is_player = true; player.use_profile_character = false; player.base_character_model = "samurai"
	player.combatant_state = CombatantState.private_practice("review",1,["","",""],["vitality_flask",""])
	world.add_child(player); player.set_physics_process(false)
	player.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var results := []
	for segment in range(5):
		var style := "father" if segment<2 else "oath"
		var enemy := Fighter.new(); enemy.set_meta("boss_model_role","dusk_father" if style=="father" else "last_oath")
		world.add_child(enemy); player.opponent = enemy; enemy.opponent = player
		EnemyAppearance.configure(enemy,style); enemy.set_physics_process(false)
		enemy.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for actor in [player,enemy]: actor.reset_for_practice(); actor.rng.seed = 5111
		enemy.ai_style = style
		enemy.hearts = 3 if segment<3 else (2 if segment==3 else 1)
		player.position = Vector3(0,.01,1.6); enemy.position = Vector3(0,.01,-1.6)
		player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
		var pilot = preload("res://tests/combat_behavior_pilot.gd").new(); pilot.actor = player
		pilot.behavior = "spam" if segment==0 else "balanced"; pilot.rng.seed = 7111
		var max_posture := 0.0
		for frame in range(600):
			await physics_frame
			pilot.tick(1.0/60)
			player.simulate_step(1.0/60); enemy.simulate_step(1.0/60)
			player.anim_player.advance(1.0/60); enemy.anim_player.advance(1.0/60)
			max_posture = maxf(max_posture,enemy.posture)
			var center := (player.position+enemy.position)*.5
			camera.position = center+Vector3(-6.3,3.7,5.4); camera.look_at(center+Vector3.UP*1.05)
			caption.text = "%s / %s / %s / %d hearts / %.1fs\nPlayer HP %.0f | Boss HP %.0f | Posture %.0f"%[phase,style,pilot.behavior,enemy.hearts,frame/60.0,player.hp,enemy.hp,enemy.posture]
			if frame in [180,360,540]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OUT+"%s-%d-%d.png"%[phase,segment,frame])
		results.append({"style":style,"segment":segment,"policy":pilot.behavior,"max_posture":max_posture,"boss_hp":enemy.hp,"player_hp":player.hp,"events":enemy.journal.events.duplicate(true)})
		pilot.actor = null; pilot = null; player.opponent = null; enemy.opponent = null
		enemy.queue_free(); await process_frame
	var output := FileAccess.open(OUT+phase+"-capture.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(results,"\t")); output.close()
	player.opponent = null; world.queue_free(); layer.queue_free()
	await process_frame; await process_frame
	print("PASS matched 50-second GL boss gameplay evidence: ",phase)
	quit()
