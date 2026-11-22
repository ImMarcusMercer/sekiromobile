extends SceneTree

func _initialize() -> void:
	create_timer(80).timeout.connect(func(): quit(1))
	call_deferred("check")

func settle() -> void:
	await process_frame
	await process_frame

func check() -> void:
	var session := GameSession.current()
	var progress := PlayerProgress.current()
	progress.save_path = "user://task2_profile_%d.json" % OS.get_process_id()
	progress.data = progress.defaults()
	progress.load_error = OK
	session.save_path = "user://task2_memories_%d.cfg" % OS.get_process_id()
	session.checkpoint_path = "user://task2_checkpoint_%d.dat" % OS.get_process_id()
	GamePreferences.current().data.pause_unfocused = false
	GamePreferences.current().data.controls_tutorial_dismissed = true
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	root.get_node("CombatSound").effects_enabled = false
	for id in range(1, 13): assert(progress.complete_stage(id, 2).error == OK)
	assert(session.start_campaign_stage(10) == OK)
	await settle()
	var arena = current_scene
	arena.player.set_physics_process(false)
	arena.enemy.set_physics_process(false)
	assert(session.read_checkpoint().stage == 10)
	assert(arena.advance_wave())
	arena.player.hp = 400
	assert(session.save_checkpoint(arena) == OK)
	var original := session.read_checkpoint()
	assert(original.wave == 1 and original.carry.hp == 400)
	# Spend stock after the checkpoint; resuming must preserve its durable use.
	assert(progress.purchase_item("vitality_flask") == OK)
	assert(session.activate_item("vitality_flask") == OK)
	var stock := progress.item_count("vitality_flask")
	assert(session.open_menu() == OK)
	await settle()
	assert(session.resume_checkpoint() == OK)
	await settle()
	arena = current_scene
	arena.player.set_physics_process(false)
	arena.enemy.set_physics_process(false)
	assert(arena.wave_index == 1 and arena.player.hp == 400)
	assert(progress.item_count("vitality_flask") == stock)
	assert(session.confirmed_sequence == 1)
	for style in BossMovesets.PROFILES:
		arena.enemy.ai_style = style
		arena.enemy.hearts = 1
		arena.enemy.ai_attack_step = 0
		var specials := 0
		for i in range(30):
			var kind := EnemyBrain.choose_attack(arena.enemy)
			assert(arena.enemy.anim_player.has_animation(kind))
			if not CombatRules.warning_type(kind).is_empty(): specials += 1
		assert(specials <= 6)
	# Dialogue captions work without audio assets and have repetition limits.
	arena.dialogue.cue("warden", "intro", true)
	assert(arena.dialogue.caption.text == CombatDialogue.LINES.warden[0])
	arena.dialogue.cue("warden", "hurt")
	assert(arena.dialogue.caption.text == CombatDialogue.LINES.warden[0])
	for id in ["gate_warden", "storm_heir"]: assert(session.record_boss_defeat(id, "campaign") == OK)
	assert(session.start_gauntlet(["gate_warden", "storm_heir"]) == OK)
	await settle()
	arena = current_scene
	assert(session.activate_item("vitality_flask") == OK)
	var carry: Dictionary = arena.capture_carry()
	carry.hp = 350.0
	assert(session.next_trial_round(carry, 12.0, 4) == OK)
	await settle()
	assert(session.read_checkpoint().trial_index == 1)
	assert(session.open_menu() == OK)
	await settle()
	assert(session.resume_checkpoint() == OK)
	await settle()
	assert(current_scene.player.hp == 350)
	assert(session.available_item("vitality_flask") == 1)
	assert(session.trial_deflects == 4 and session.trial_elapsed == 12.0)
	for id in CampaignCatalog.OPTIONAL:
		assert(session.start_optional(id) == OK)
		await settle()
		arena = current_scene
		assert(arena.encounter.boss == id)
		arena.player.set_physics_process(false)
		arena.enemy.set_physics_process(false)
		if id == "twin_beasts":
			assert(arena.advance_wave())
			assert(arena.wave_index == 1 and not arena.advance_wave())
		arena.show_results(true)
		assert(session.reflection_available(id))
		assert(session.available_item("vitality_flask") == session.PRACTICE_FLASKS)
	assert(session.start_move_practice("sweep") == OK)
	await settle()
	arena = current_scene
	assert(arena.enemy.ai_style == "training" and arena.player.training_invulnerable)
	assert(not session.uses_persistent_inventory())
	# Performance changes bounded first-clear credits, never repeat rewards.
	var low := progress.complete_stage(13, 1, 0.0)
	assert(low.credits == roundi(CampaignCatalog.stage(13).credits * 0.8))
	assert(progress.complete_stage(13, 3, 1.0).credits == 0)
	var high := progress.complete_stage(14, 3, 1.0)
	assert(high.credits == roundi(CampaignCatalog.stage(14).credits * 1.2))
	for path in [progress.save_path, session.save_path, session.checkpoint_path]:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("PASS: campaign wave checkpoint roundtrip, durable spent stock, optional encounters/unlocks, practice mode, missing voice fallback, cooldown and bounded/idempotent rewards")
	quit()
