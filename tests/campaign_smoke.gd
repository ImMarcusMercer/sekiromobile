extends SceneTree

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	call_deferred("check")

func settle() -> void:
	await process_frame
	await process_frame

func cleanup_save(path: String) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func check() -> void:
	var records := OfflineRecords.current()
	var original_records_path := records.save_path
	var original_records := records.records.duplicate(true)
	records.save_path = "user://campaign_records_smoke_%d.json" % OS.get_process_id()
	records.records = {}
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := PlayerProgress.current()
	var session := GameSession.current()
	var original_profile_path := progress.save_path
	var original_data := progress.data.duplicate(true)
	var original_error := progress.load_error
	var original_memory_path := session.save_path
	var original_memories := session.unlocked_bosses.duplicate()
	progress.save_path = "user://campaign_smoke_%d.json" % OS.get_process_id()
	session.save_path = "user://campaign_memories_smoke_%d.cfg" % OS.get_process_id()
	progress.load_profile()
	session.load_memories()
	assert(session.start_campaign_stage(2) == ERR_UNAUTHORIZED)
	assert(session.start_campaign_stage(1) == OK)
	await settle()
	var scene = current_scene
	scene.enemy.set_physics_process(false)
	assert(scene.encounter.id == 1 and scene.enemy.ai_style == "novice")
	assert(scene.objective_label.text.contains("Timber Gate"))
	scene.enemy.clear_actions()
	scene.enemy.guarding = false
	scene.enemy.hearts = 1
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.player)
	assert(scene.deathblow_active)
	await create_timer(2.65).timeout
	assert(scene.results_panel.visible and scene.results_next.visible)
	assert(progress.data.cleared_stages == [1] and progress.data.credits >= 16 and progress.data.credits <= 24)
	assert(progress.data.skill_points >= 1 and progress.data.skill_points <= 3)
	var earned := progress.data.duplicate(true)
	scene.show_results(true)
	assert(progress.data == earned)
	# Visit every stage with its configured arena/objective/AI, then save each clear.
	for id in range(2, 6):
		assert(session.start_campaign_stage(id) == OK)
		await settle()
		scene = current_scene
		scene.enemy.set_physics_process(false)
		var entry := CampaignCatalog.stage(id)
		assert(scene.arena.style == entry.arena and scene.enemy.ai_style == entry.style)
		assert(scene.objective_label.text.contains(entry.title))
		assert(session.record_campaign_win().error == OK)
	assert(session.start_campaign_stage(6) == OK)
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	assert(scene.enemy.ai_style == "warden" and not session.unlocked_bosses.has("gate_warden"))
	scene.enemy.clear_actions()
	scene.enemy.guarding = false
	scene.enemy.hearts = 1
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.player)
	assert(scene.deathblow_active)
	await create_timer(2.65).timeout
	assert(progress.data.cleared_stages.size() == 6)
	assert(session.reflection_available("gate_warden"))
	assert(scene.results_panel.visible and scene.results_next.visible)
	assert(progress.purchase_flask() == OK)
	var inventory_before := progress.data.duplicate(true)
	assert(session.open_reflection("gate_warden") == OK)
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	assert(scene.encounter_id == "gate_warden" and scene.enemy.ai_style == "warden")
	assert(not session.permits_rewards() and not session.uses_persistent_inventory())
	assert(session.available_item("vitality_flask") == GameSession.PRACTICE_FLASKS)
	scene.player.hp = 500
	assert(scene.player.begin_heal())
	await create_timer(1.35).timeout
	assert(progress.data == inventory_before)
	scene.enemy.clear_actions()
	scene.enemy.guarding = false
	scene.enemy.hearts = 1
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.player)
	assert(scene.deathblow_active)
	await create_timer(2.65).timeout
	assert(scene.results_detail.text.contains("no rewards"))
	assert(progress.data == inventory_before)
	assert(reload_current_scene() == OK)
	await settle()
	assert(session.available_item("vitality_flask") == GameSession.PRACTICE_FLASKS)
	progress.load_profile()
	session.load_memories()
	assert(progress.data == inventory_before and session.unlocked_bosses.has("gate_warden"))
	cleanup_save(progress.save_path)
	cleanup_save(records.save_path)
	records.save_path = original_records_path
	records.records = original_records
	cleanup_save(session.save_path)
	progress.save_path = original_profile_path
	progress.data = original_data
	progress.load_error = original_error
	session.save_path = original_memory_path
	session.unlocked_bosses.assign(original_memories)
	CombatAudio.stop_effects()
	current_scene.queue_free()
	await process_frame
	await create_timer(0.12).timeout
	print("PASS: campaign stage selection/objectives/AI, real victory rewards, repeat protection, boss unlock, playable rewardless Reflection, temporary supplies and saved progress")
	quit()
