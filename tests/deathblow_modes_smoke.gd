extends SceneTree

func _initialize() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	call_deferred("check")

func make_match(mode: String) -> Node3D:
	GameSession.current().mode = "test"
	var arena = load("res://scenes/Main.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.encounter_mechanics.set_process(false)
	arena.player.set_physics_process(false)
	arena.enemy.set_physics_process(false)
	arena.player.position = Vector3(0, 0.1, 0)
	arena.enemy.position = Vector3(0, 0.1, -2)
	GameSession.current().mode = mode
	return arena

func close_match(arena: Node3D) -> void:
	if arena.deathblow_tween != null and arena.deathblow_tween.is_valid(): arena.deathblow_tween.kill()
	arena.queue_free()

func check() -> void:
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	var session := GameSession.current()
	for mode in ["test", "single_player", "campaign", "reflection", "gauntlet", "seasonal"]:
		var arena := make_match(mode)
		await physics_frame
		arena.enemy.begin_stagger()
		assert(arena.try_posture_execution())
		assert(arena.enemy.hearts == 2 and arena.enemy.hp == 0, "Single-player heart must be immediate: " + mode)
		arena.update_deathblow(1.0)
		arena.update_deathblow(1.2)
		assert(arena.enemy.hearts == 2, "Impact must not take a second heart")
		arena.deathblow_tween.kill()
		arena.finish_deathblow()
		assert(arena.enemy.hp == 1000 and arena.enemy.hearts == 2 and not arena.enemy.combat_locked)
		close_match(arena)
		await process_frame
	for mode in ["pvp", "practice", "practice_pvp", "classic", "ranked", "private_room"]:
		var arena := make_match(mode)
		await physics_frame
		arena.enemy.hp = 700
		arena.enemy.buff_id = "crimson_sugar"
		arena.enemy.buff_left = 10
		arena.enemy.begin_stagger()
		assert(arena.try_posture_execution())
		assert(arena.enemy.hearts == 3 and arena.enemy.hp == 700)
		# Mode is captured when the execution begins, not read halfway through it.
		session.mode = "test"
		arena.update_deathblow(1.0)
		assert(arena.enemy.hearts == 3 and arena.enemy.hp == 350)
		arena.update_deathblow(1.2)
		assert(arena.enemy.hp == 350)
		arena.deathblow_tween.kill()
		arena.finish_deathblow()
		assert(arena.enemy.hp == 350 and arena.enemy.hearts == 3 and arena.enemy.posture == 0)
		assert(arena.enemy.buff_id == "crimson_sugar" and not arena.enemy.combat_locked)
		close_match(arena)
		await process_frame
	# PvP damage can still cause normal HP depletion; it does not bypass HP.
	var arena := make_match("classic")
	await physics_frame
	arena.enemy.hp = 100
	arena.enemy.hearts = 1
	arena.enemy.begin_stagger()
	assert(arena.try_posture_execution() and arena.enemy.hearts == 1)
	arena.update_deathblow(1.0)
	assert(arena.enemy.hp == 0 and arena.enemy.hearts == 0)
	session.mode = "test"
	arena.deathblow_tween.kill()
	arena.finish_deathblow()
	assert(arena.deathblow_finished and arena.game_over)
	close_match(arena)
	await process_frame
	print("PASS: immediate single-player heart, idempotent impact, PvP vitality-only damage/preserved HP and buffs, mode snapshot and normal lethal HP depletion")
	quit()
