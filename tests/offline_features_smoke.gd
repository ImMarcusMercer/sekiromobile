extends SceneTree

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	call_deferred("check")

func settle() -> void:
	await process_frame
	await process_frame

func clean(path: String) -> void:
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func kill_enemy(scene: Node3D) -> void:
	scene.enemy.clear_actions()
	scene.enemy.guarding = false
	scene.enemy.combat_locked = false
	scene.enemy.hearts = 1
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 5.0, "posture": 1.0}, "light", scene.player)

func check() -> void:
	GameSession.current().controls_tutorial_shown = true
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	var prefs := GamePreferences.current()
	var progress := PlayerProgress.current()
	var session := GameSession.current()
	var records := OfflineRecords.current()
	var old := {"prefs_path": prefs.save_path, "prefs": prefs.data.duplicate(true), "progress_path": progress.save_path, "progress": progress.data.duplicate(true), "progress_error": progress.load_error, "memory_path": session.save_path, "memories": session.unlocked_bosses.duplicate(), "records_path": records.save_path, "records": records.records.duplicate(true)}
	var prefix := "user://offline_features_%d" % OS.get_process_id()
	prefs.save_path = prefix + "_settings.cfg"
	progress.save_path = prefix + "_profile.json"
	session.save_path = prefix + "_memories.cfg"
	records.save_path = prefix + "_records.json"
	progress.load_profile()
	session.load_memories()
	records.records = {}
	var test_defaults := prefs.defaults()
	test_defaults.pause_unfocused = false
	assert(prefs.commit(test_defaults) == OK)
	assert(prefs.set_option("sfx_volume", 0.4) == OK)
	assert(prefs.set_option("muted", true) == OK)
	assert(prefs.set_option("camera_distance", 7.0) == OK)
	assert(prefs.set_option("reduced_motion", true) == OK)
	assert(prefs.rebind("dash", KEY_C) == OK)
	prefs.load_settings()
	assert(prefs.data.muted and prefs.data.camera_distance == 7 and prefs.key("dash") == KEY_C)
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	assert(prefs.rebind("jump", KEY_C) == OK and prefs.key("dash") == KEY_SPACE) # swap
	assert(prefs.rebind("jump", KEY_ESCAPE) == ERR_INVALID_PARAMETER)
	assert(prefs.commit(test_defaults) == OK)
	assert(records.record_clear("sample", 20.0, 2) == OK)
	assert(records.record_clear("sample", 30.0, 4) == OK)
	records.load_records()
	assert(records.records.sample.best_time == 20 and records.records.sample.deflects == 4)
	var before_record := records.records.duplicate(true)
	records.save_path = prefix + "/missing/record.json"
	assert(records.record_clear("sample", 10.0, 9) != OK and records.records == before_record)
	records.save_path = prefix + "_records.json"
	assert(session.start_duel(0, true) == OK)
	await settle()
	var scene = current_scene
	scene.enemy.set_physics_process(false)
	scene.player.position.y = -10
	scene.player._physics_process(1.0 / 60.0)
	assert(scene.player.position.y > 0 and scene.player.hp == 900)
	scene.player.reset_for_practice()
	scene.player.start_attack("heavy")
	press(KEY_ESCAPE)
	var timer: float = scene.player.attack_left
	var elapsed: float = scene.fight_seconds
	await create_timer(0.15, true).timeout
	assert(paused and scene.player.attack_left == timer and scene.fight_seconds == elapsed)
	press(KEY_ESCAPE)
	assert(not paused)
	scene.player.reset_for_practice()
	assert(prefs.rebind("dash", KEY_C) == OK)
	press(KEY_C)
	assert(scene.player.dash_left > 0)
	assert(prefs.commit(test_defaults) == OK)
	scene.player.reset_for_practice()
	for down in [true, false]:
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_X
		pad.pressed = down
		Input.parse_input_event(pad)
		Input.flush_buffered_events()
	assert(scene.player.attack_left > 0)
	var jump_pad := InputEventJoypadButton.new()
	jump_pad.button_index = JOY_BUTTON_A
	jump_pad.pressed = true
	Input.parse_input_event(jump_pad)
	Input.flush_buffered_events()
	assert(scene.player.jump_buffer_left > 0 and not paused and current_scene == scene)
	jump_pad = jump_pad.duplicate()
	jump_pad.pressed = false
	Input.parse_input_event(jump_pad)
	Input.flush_buffered_events()
	assert(session.start_tutorial() == OK)
	await settle()
	scene = current_scene
	var lesson: TrainingLesson = scene.tutorial
	assert(lesson.step == 0 and scene.enemy.ai_style == "training")
	var economy_before := progress.data.duplicate(true)
	scene.player.position.x += 1.4
	lesson._process(0)
	assert(lesson.step == 1)
	await create_timer(0.15).timeout
	press(KEY_SPACE)
	await create_timer(0.1).timeout
	assert(lesson.step == 2)
	await create_timer(0.8).timeout
	scene.player.start_attack("light")
	scene.player.resolve_attack()
	assert(lesson.step == 3)
	scene.player.clear_actions()
	scene.player.reaction_left = 0
	scene.player.begin_guard()
	scene.enemy.start_attack("light")
	scene.enemy.resolve_attack()
	assert(lesson.step == 4)
	scene.player.clear_actions()
	scene.player.end_guard()
	scene.player.reaction_left = 0
	assert(scene.player.start_dash())
	scene.enemy.start_attack("thrust")
	scene.enemy.resolve_attack()
	assert(lesson.step == 5)
	scene.player.clear_actions()
	scene.player.reaction_left = 0
	scene.player.position.y = 1.3
	scene.player.velocity.y = 1
	await physics_frame
	await physics_frame
	scene.enemy.start_attack("sweep")
	assert(scene.player.try_jump_counter())
	assert(lesson.step == 6)
	assert(scene.player.use_art(0))
	assert(lesson.step == 7)
	await create_timer(0.7).timeout
	assert(scene.player.begin_heal())
	await create_timer(1.3).timeout
	assert(lesson.step == 8)
	assert(scene.try_posture_execution())
	await create_timer(2.65).timeout
	assert(scene.game_over and scene.results_title.text == "TRAINING COMPLETE")
	assert(progress.data == economy_before)
	# Visit every stage, its actual scene content, sequential rewards and unlocks.
	assert(CampaignCatalog.STAGES.size() == 54)
	for id in range(1, 55):
		assert(session.start_campaign_stage(id) == OK)
		await settle()
		scene = current_scene
		scene.player.set_physics_process(false)
		scene.enemy.set_physics_process(false)
		scene.set_process(false)
		assert(scene.encounter.id == id and scene.enemy.ai_style == scene.encounter.style)
		assert(scene.arena.style == scene.encounter.arena)
		if scene.enemy.ai_style in ["hound", "rooster"]:
			assert(scene.enemy.visual.get_node_or_null("Creature") != null)
		if scene.encounter.get("objective", "duel") == "lanterns":
			assert(scene.enemy.combat_locked)
			for lantern in scene.encounter_mechanics.lanterns:
				scene.player.global_position = lantern.global_position
				scene.encounter_mechanics._process(0)
			assert(not scene.enemy.combat_locked and scene.encounter_mechanics.lantern_index == 3)
		if not scene.encounter.boss.is_empty():
			scene.enemy.hearts = 1
			scene.encounter_mechanics._process(0.01)
			assert(scene.encounter_mechanics.second_phase and scene.enemy.ai_pressure < 1)
		if scene.enemy.ai_style == "storm":
			scene.encounter_mechanics.clock = 100
			scene.player.begin_guard()
			scene.encounter_mechanics.launch_projectile()
			assert(scene.encounter_mechanics.projectiles.size() >= 1)
			for tick in range(20): scene.encounter_mechanics._process(0.1)
			assert(scene.player.hp == 1000 and scene.enemy.posture >= 100)
		if scene.enemy.ai_style == "dragon":
			scene.encounter_mechanics.clock = 100
			scene.encounter_mechanics.mark_lightning()
			assert(scene.encounter_mechanics.hazards.size() >= 1)
			scene.encounter_mechanics._process(1.0)
			assert(scene.player.hp == 915)
			scene.encounter_mechanics.mark_lightning()
			scene.player.position.x += 4
			scene.encounter_mechanics._process(1.0)
			assert(scene.player.hp == 915)
		if scene.arena.style == 1:
			assert(scene.arena.find_children("ReedBatch*", "MultiMeshInstance3D", false, false).size() == 3)
		assert(session.record_campaign_win().error == OK)
	assert(progress.data.cleared_stages.size() == 54 and progress.data.xp == 2025 and progress.player_level() == 21)
	var all_rewards := progress.data.duplicate(true)
	assert(session.record_campaign_win().error == OK and progress.data == all_rewards)
	progress.load_profile()
	session.load_memories()
	assert(progress.data == all_rewards and session.unlocked_bosses.size() == 9)
	for chapter in CampaignCatalog.CHAPTERS: assert(session.reflection_available(chapter.boss))
	# Multi-opponent stages preserve player resources and only finish after every wave.
	assert(session.start_campaign_stage(10) == OK)
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	scene.player.hp = 700
	kill_enemy(scene)
	await create_timer(2.65).timeout
	assert(scene.wave_index == 1 and not scene.game_over and not scene.results_panel.visible)
	assert(scene.player.hp == 700 and scene.enemy.hearts == 3)
	scene.enemy.set_physics_process(false)
	kill_enemy(scene)
	await create_timer(2.65).timeout
	assert(scene.results_panel.visible and scene.game_over and progress.data == all_rewards)
	# A real two-boss trial carries combat resources and supplies between scenes.
	assert(session.start_gauntlet(["gate_warden", "ash_demon"]) == ERR_UNAUTHORIZED)
	assert(session.start_gauntlet(["gate_warden", "storm_heir"]) == OK)
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	assert(session.activate_item("vitality_flask") == OK)
	scene.player.hp = 650
	scene.player.hearts = 2
	scene.player.focus = 30
	scene.player.art_cooldowns.whirlwind = 2.0
	scene.perfect_deflects = 3
	kill_enemy(scene)
	await create_timer(2.65).timeout
	assert(scene.results_next.visible)
	scene.results_next.pressed.emit()
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	assert(session.trial_index == 1 and scene.encounter_id == "storm_heir")
	assert(scene.player.hearts == 2 and scene.player.hp == 650 and scene.player.focus == 30)
	assert(session.available_item("vitality_flask") == 1)
	assert(scene.player.art_cooldowns.whirlwind > 1.5)
	kill_enemy(scene)
	await create_timer(2.65).timeout
	assert(scene.results_title.text == "TRIAL COMPLETE" and not scene.results_next.visible, "title=%s paused=%s active=%s hearts=%s" % [scene.results_title.text, paused, scene.deathblow_active, scene.enemy.hearts])
	assert(records.records.has("trial:gate_warden,storm_heir"))
	assert(records.records["trial:gate_warden,storm_heir"].deflects == 3)
	assert(progress.data == all_rewards)
	assert(session.retry_attempt() == OK)
	await settle()
	assert(session.trial_index == 0 and current_scene.player.hearts == 3 and session.available_item("vitality_flask") == 2)
	assert(session.open_reflection("storm_heir") == OK)
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	kill_enemy(scene)
	await create_timer(2.65).timeout
	assert(records.records.has("reflection:storm_heir") and progress.data == all_rewards)
	assert(session.open_menu() == OK)
	await settle()
	current_scene.show_options()
	current_scene.settings_panel.open_section("camera")
	assert(current_scene.find_children("*", "HSlider", true, false).size() == 2)
	if DisplayServer.get_name() != "headless":
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-offline-options.png")
	current_scene.queue_free()
	await process_frame
	for path in [prefs.save_path, progress.save_path, session.save_path, records.save_path]: clean(path)
	prefs.save_path = old.prefs_path
	prefs.data = old.prefs
	prefs.apply_audio()
	progress.save_path = old.progress_path
	progress.data = old.progress
	progress.load_error = old.progress_error
	session.save_path = old.memory_path
	session.unlocked_bosses.assign(old.memories)
	records.save_path = old.records_path
	records.records = old.records
	print("PASS: saved options/rebinding/controller/pause, nine guided lessons, 54 sequential stages/9 bosses/5 layouts, creature models, lantern objectives, boss phases/projectiles/hazards, batched reeds, durable records, real rewardless gauntlet carryover/retry and boss replays")
	quit()
