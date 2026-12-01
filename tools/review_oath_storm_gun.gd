extends SceneTree

const OUT := "res://docs/oath_storm_gun_evidence/"
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("storm_gun_movie")
	GamePreferences.current().data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = true
	root.size = Vector2i(960,540); root.content_scale_size = root.size
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new(); root.add_child(world)
	var arena := ArenaBuilder.new(); world.add_child(arena); arena.build(0)
	var player := Fighter.new(); player.is_player = true; player.use_profile_character = false; player.base_character_model = "samurai"
	var enemy := Fighter.new(); enemy.ai_style = "oath"; enemy.set_meta("boss_model_role","last_oath")
	world.add_child(player); world.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	EnemyAppearance.configure(enemy,"oath")
	for actor in [player,enemy]:
		actor.set_physics_process(false)
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var camera := Camera3D.new(); camera.fov = 44; world.add_child(camera)
	var layer := CanvasLayer.new(); root.add_child(layer)
	var caption := Label.new(); layer.add_child(caption); caption.position = Vector2(18,12)
	caption.add_theme_font_size_override("font_size",19); caption.add_theme_color_override("font_outline_color",Color.BLACK); caption.add_theme_constant_override("outline_size",5)
	var results := []
	for segment in range(4):
		for actor in [player,enemy]: actor.reset_for_practice(); actor.rng.seed = 811; actor.journal.events.clear()
		enemy.ai_style = "oath"; enemy.hearts = 2 if segment==0 else 1; enemy.ai_clock = 999
		player.position = Vector3(0,.02,3.3); enemy.position = Vector3(0,.02,0)
		player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
		player.begin_guard(); var return_queued := false
		for frame in range(390):
			await physics_frame
			if frame==18:
				var id := "oath_fivefold_gale" if segment==0 else "oath_storm_spear_verdict"
				if segment>0: enemy.ai_attack_step = 5; enemy.move_sequence.special_ticket = 5
				assert(enemy.move_sequence.begin(id))
			if segment in [1,2] and frame==110: player.end_guard(); player.request_jump()
			if segment==1 and player.lightning.charged and not return_queued:
				return_queued = true; player.command("light_down")
			for actor in [player,enemy]:
				actor.anim_player.advance(1.0/60); actor.base_character.pose_driver.apply_pose()
				actor.simulate_step(1.0/60)
			if is_instance_valid(enemy.move_sequence.effects):
				enemy.move_sequence.effects.set_physics_process(false)
				enemy.move_sequence.effects._physics_process(1.0/60)
			var center := (player.position+enemy.position)*.5
			camera.position = center+Vector3(-5.8,3.1,5.1); camera.look_at(center+Vector3.UP*1.2)
			if segment==0 and frame<165:
				camera.position = enemy.position+Vector3(-3,2.6,3.6); camera.look_at(enemy.position+Vector3.UP*1.65)
			var title: String = ["SIDEARM / FIVE DEFLECTABLE BULLETS","JUMP, CATCH, ATTACK TO RETURN","CATCH BUT LAND WITHOUT RETURN","GROUND HIT / GUARD CANNOT STOP LIGHTNING"][segment]
			caption.text = "SCRIPTED GODOT DEMONSTRATION / "+title+"\nPlayer HP %.0f | Boss HP %.0f | Held %s | Shock %.2fs | %.2fs"%[player.hp,enemy.hp,str(player.lightning.charged),player.lightning.shock_left,frame/60.0]
			if frame in [70,105,130,145,190,300]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OUT+"demo-%d-%d.png"%[segment,frame])
		results.append({"segment":segment,"player_hp":player.hp,"boss_hp":enemy.hp,"player_events":player.journal.events.duplicate(true),"boss_events":enemy.journal.events.duplicate(true)})
		if segment==1: assert(player.hp==1000 and enemy.hp==350,"Demonstration must actually return a captured strike")
		if segment in [2,3]: assert(player.hp>=350 and player.hp<=450,"Demonstration must actually apply the lightning punishment")
	var output := FileAccess.open(OUT+"capture.json",FileAccess.WRITE); output.store_string(JSON.stringify(results,"\t")); output.close()
	print("PASS 26s actual gun, jump/channel/release, successful return, missed return and ground-shock GL demonstration")
	player.opponent = null; enemy.opponent = null; world.queue_free(); layer.queue_free()
	await process_frame; await process_frame
	quit()
