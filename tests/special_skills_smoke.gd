extends SceneTree

var scene: Node3D
var fighter: Fighter
var foe: Fighter

func _initialize() -> void:
	create_timer(35).timeout.connect(func(): quit(1))
	call_deferred("check")

func reset_pair() -> void:
	fighter.reset_for_practice()
	foe.reset_for_practice()
	fighter.global_position = Vector3(0, 0.1, 0)
	foe.global_position = Vector3(0, 0.1, -2)
	fighter.visual.rotation.y = 0
	foe.visual.rotation.y = PI
	scene.attack_sources.clear()
	scene.guard_sources.clear()
	scene.hold_guard = false

func simulate(seconds: float) -> void:
	for i in range(ceili(seconds * 120)):
		fighter._physics_process(1.0 / 120.0)
		# Keep the bot stationary while advancing its defense/reaction timers.
		foe.reaction_left = maxf(0, foe.reaction_left - 1.0 / 120.0)
		foe.deflect_left = maxf(0, foe.deflect_left - 1.0 / 120.0)

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func mouse(button: MouseButton, pressed: bool, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = point
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func cleanup(path: String) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	var progress := PlayerProgress.current()
	var original_path := progress.save_path
	var original_data := progress.data.duplicate(true)
	var original_error := progress.load_error
	progress.save_path = "user://special_skills_smoke_%d.json" % OS.get_process_id()
	progress.load_profile()
	# Older profiles gain new defaults without losing flasks, credits or clears.
	var legacy := {"version": 1, "cleared_stages": [1], "credits": 200, "skill_points": 3, "inventory": {"vitality_flask": 4}}
	assert(progress.commit(legacy) == OK)
	assert(progress.item_count("vitality_flask") == 4 and progress.data.owned_arts == ["whirlwind"])
	assert(progress.purchase_art("flowing_edge") == OK)
	assert(progress.purchase_art("flowing_edge") != OK)
	assert(progress.equip(true, 1, "flowing_edge") == OK)
	assert(progress.equip(false, 1, "blood_oath_sugar") == OK)
	assert(progress.save_loadout("Duel") == OK)
	assert(progress.equip(true, 0, "flowing_edge") == OK)
	assert(progress.data.art_slots == ["flowing_edge", "whirlwind", ""])
	assert(progress.use_loadout("Duel") == OK)
	assert(progress.data.art_slots == ["whirlwind", "flowing_edge", ""])
	assert(progress.upgrade("vitality") == OK and progress.upgrade("posture") == OK)
	progress.load_profile()
	assert(progress.data.upgrades.vitality == 1 and progress.data.skill_points == 1)
	assert(progress.player_level() == 1)
	var reward := progress.complete_stage(2, 2)
	assert(reward.error == OK and reward.art == "piercing_gale" and progress.data.xp == 25)
	var rewarded := progress.data.duplicate(true)
	assert(progress.complete_stage(2, 3).error == OK and progress.data == rewarded)
	for id in range(3, 6): assert(progress.complete_stage(id, 1).error == OK)
	assert(progress.data.xp == 100 and progress.player_level() == 2)
	# Invalid equipment / negative stocks fail closed.
	var invalid := progress.data.duplicate(true)
	invalid.item_slots = ["not_an_item", ""]
	assert(progress.commit(invalid) == ERR_INVALID_DATA)
	var before := progress.data.duplicate(true)
	progress.save_path = "user://missing_directory_no_write/profile.json"
	assert(progress.purchase_item("steadfast_charm") != OK and progress.data == before)
	progress.save_path = "user://special_skills_smoke_%d.json" % OS.get_process_id()
	var session := GameSession.current()
	session.mode = "ranked"
	session.prepare_attempt()
	var stale := session.attempt_snapshot()
	var nonce := session.attempt_nonce
	assert(session.confirm_item("vitality_flask", nonce, 1) == OK)
	assert(session.confirm_item("vitality_flask", nonce, 1) == ERR_ALREADY_EXISTS)
	assert(session.available_item("vitality_flask") == 1 and progress.item_count("vitality_flask") == 3)
	assert(session.confirm_item("vitality_flask", nonce, 2) == OK)
	assert(session.confirm_item("vitality_flask", nonce, 3) == ERR_UNAVAILABLE)
	# Simulate reconnect from a stale snapshot: saved uses/sequence win.
	session.match_used.clear()
	session.confirmed_sequence = 0
	progress.load_profile()
	assert(session.restore_attempt(stale) == OK)
	assert(session.available_item("vitality_flask") == 0 and session.confirmed_sequence == 2)
	assert(session.confirm_item("vitality_flask", nonce, 2) == ERR_ALREADY_EXISTS)
	assert(session.confirm_item("vitality_flask", "different_match", 99) != OK)
	# Practice allowance is independent of stock, equally two of each, no profile mutation.
	session.mode = "private"
	session.prepare_attempt()
	before = progress.data.duplicate(true)
	for id in SkillCatalog.ITEMS: assert(session.available_item(id) == 2)
	assert(session.activate_item("crimson_sugar") == OK)
	assert(progress.data == before and session.available_item("crimson_sugar") == 1)
	assert(session.restore_attempt(session.attempt_snapshot()) == OK)
	# Test the actual arena and input routing.
	session.mode = "test"
	scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	fighter = scene.player
	foe = scene.enemy
	fighter.set_physics_process(false)
	foe.set_physics_process(false)
	await physics_frame
	await process_frame
	reset_pair()
	assert(fighter.max_hp == 1000 and fighter.max_posture == 800) # normalized practice
	key(KEY_SHIFT, true)
	key(KEY_SHIFT, false)
	assert(fighter.dash_left > 0 and fighter.jump_buffer_left == 0)
	reset_pair()
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	assert(fighter.jump_buffer_left > 0 and fighter.dash_left == 0)
	reset_pair()
	mouse(MOUSE_BUTTON_LEFT, true, Vector2(650, 400))
	assert(fighter.light_pending)
	# Release over a GUI control still ends the world attack.
	mouse(MOUSE_BUTTON_LEFT, false, scene.heal_button.global_position + Vector2(37, 37))
	assert(not fighter.light_pending and fighter.attack_left > 0)
	reset_pair()
	mouse(MOUSE_BUTTON_RIGHT, true, Vector2(650, 400))
	assert(fighter.guarding and fighter.deflect_left > 0)
	mouse(MOUSE_BUTTON_RIGHT, false, Vector2(650, 400))
	assert(not fighter.guarding)
	# UI clicks do not begin a world attack; mixing sources doesn't release early.
	mouse(MOUSE_BUTTON_LEFT, true, scene.heal_button.global_position + Vector2(37, 37))
	assert(not fighter.light_pending)
	mouse(MOUSE_BUTTON_LEFT, false, scene.heal_button.global_position + Vector2(37, 37))
	reset_pair()
	scene.begin_player_light("key")
	scene.begin_player_light("mouse")
	scene.release_player_light("mouse")
	assert(fighter.light_pending)
	scene.release_player_light("key")
	assert(not fighter.light_pending and fighter.attack_left > 0)
	var sequence := fighter.command_sequence
	assert(not fighter.submit_command(sequence, fighter.journal.tick, "jump"))
	assert(not fighter.submit_command(sequence + 1, fighter.journal.tick - 7, "jump"))
	assert(not fighter.submit_command(sequence + 1, fighter.journal.tick, "dash", {"direction": Vector2(INF, 0)}))
	assert(not fighter.submit_command(sequence + 1, fighter.journal.tick, "item", {"id": "crimson_sugar"}))
	# Real volumes: narrow thrust misses laterally; high/low geometry matters.
	reset_pair()
	assert(fighter.hurt_volume.collision_layer == 2 and fighter.hit_volume.collision_mask == 2)
	assert(CombatGeometry.overlaps(fighter, foe, CombatRules.attack_profile("light")))
	var wall := StaticBody3D.new()
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(3, 3, 0.2)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	root.add_child(wall)
	wall.position = Vector3(0, 1, -1)
	await physics_frame
	await physics_frame
	assert(not CombatGeometry.overlaps(fighter, foe, CombatRules.attack_profile("light")))
	wall.queue_free()
	await process_frame
	await physics_frame
	foe.position.x = 1.3
	assert(not CombatGeometry.overlaps(fighter, foe, CombatRules.attack_profile("thrust")))
	assert(CombatGeometry.overlaps(fighter, foe, CombatRules.attack_profile("spin")))
	foe.position = Vector3(0, 1.4, -2)
	assert(not CombatGeometry.overlaps(fighter, foe, CombatRules.attack_profile("sweep")))
	foe.position.y = 0.1
	assert(CombatGeometry.overlaps(fighter, foe, CombatRules.attack_profile("sweep")))
	reset_pair()
	foe.begin_guard()
	assert(foe.receive_attack({"hp": 30.0, "posture": 30.0}, "sweep", fighter) == "HIT")
	foe.reset_for_practice()
	foe.begin_guard()
	assert(foe.receive_attack({"hp": 30.0, "posture": 30.0}, "grab", fighter) == "HIT")
	assert(CombatRules.warning_type("sweep") == "SWEEP" and CombatRules.warning_type("grab") == "GRAB")
	reset_pair()
	fighter.position.y = 1.3
	fighter.was_airborne = true
	assert(fighter.select_light_attack() == "aerial")
	foe.start_attack("sweep")
	assert(fighter.try_jump_counter() and foe.posture == 160 and fighter.velocity.y > 0)
	assert(not fighter.try_jump_counter())
	# Arts spend exactly once, reject insufficient focus, cooldown, locked state, unequipped Art.
	reset_pair()
	assert(not fighter.use_art(0))
	fighter.focus = 100
	assert(fighter.use_art(0))
	assert(fighter.focus == 75 and fighter.art_cooldowns.whirlwind == 5)
	assert(not fighter.use_art(0))
	simulate(0.65)
	assert(foe.hp < 950)
	fighter.clear_actions()
	assert(not fighter.use_art(0) and fighter.focus == 79)
	assert(not fighter.activate_art("ash_reversal"))
	# Two-hit Art and interruption of its second hit.
	reset_pair()
	session.art_slots = ["flowing_edge", "ash_reversal", "iron_descent"]
	fighter.focus = 100
	assert(fighter.use_art(0))
	simulate(0.22)
	var first_hp := foe.hp
	assert(first_hp < 1000)
	simulate(0.35)
	assert(foe.hp < first_hp)
	reset_pair()
	fighter.focus = 100
	assert(fighter.use_art(0))
	simulate(0.22)
	first_hp = foe.hp
	fighter.receive_attack({"hp": 20.0, "posture": 10.0}, "light", foe)
	simulate(0.4)
	assert(foe.hp == first_hp)
	reset_pair()
	fighter.focus = 100
	assert(fighter.use_art(1))
	assert(fighter.receive_attack({"hp": 20.0, "posture": 30.0}, "light", foe) == "DEFLECT")
	assert(foe.hp == 955 and fighter.hp == 1000)
	reset_pair()
	session.art_slots = ["piercing_gale", "iron_descent", "whirlwind"]
	fighter.focus = 100
	assert(fighter.use_art(0))
	foe.start_dash()
	simulate(0.34)
	assert(fighter.posture >= 260 and foe.hp == 1000) # Gale can be Mikiri countered.
	reset_pair()
	fighter.focus = 100
	assert(fighter.use_art(1))
	simulate(0.62)
	assert(foe.posture >= 160 and foe.hp < 1000)
	# Consumables: interrupted casts spend nothing, Charm reduction, sugar expiry and replacement.
	reset_pair()
	session.prepare_attempt()
	fighter.posture = 400
	assert(fighter.begin_use_item("steadfast_charm"))
	fighter.receive_attack({"hp": 10.0, "posture": 10.0}, "light", foe)
	assert(session.available_item("steadfast_charm") == 2)
	simulate(0.4)
	assert(fighter.begin_use_item("steadfast_charm"))
	simulate(0.82)
	assert(fighter.posture >= 250 and fighter.posture <= 290 and session.available_item("steadfast_charm") == 1)
	assert(not fighter.begin_use_item("crimson_sugar")) # cooldown
	simulate(3.1)
	assert(fighter.begin_use_item("crimson_sugar"))
	simulate(0.82)
	assert(fighter.buff_id == "crimson_sugar" and fighter.buff_left > 11.9)
	simulate(3.1)
	assert(fighter.begin_use_item("blood_oath_sugar"))
	simulate(0.82)
	assert(fighter.buff_id == "blood_oath_sugar" and fighter.health_cap() == 650 and fighter.hp == 650)
	# Reseed at impact to compare the applied buff with the same unbuffed roll.
	fighter.rng.seed = 1234
	var expected_rng := RandomNumberGenerator.new()
	expected_rng.seed = 1234
	var expected_damage := CombatRules.roll_damage(CombatRules.attack_profile("heavy"), expected_rng)
	fighter.attack_kind = "heavy"
	fighter.attack_serial += 1
	fighter.resolve_attack()
	assert(is_equal_approx(foe.hp, 1000 - float(expected_damage.hp) * 1.25))
	assert(is_equal_approx(foe.posture, float(expected_damage.posture) * 1.25))
	simulate(10.1)
	assert(fighter.buff_id == "" and fighter.health_cap() == 1000 and fighter.hp == 650) # no free heal on expiry
	# Seeded simulations produce the same rolls; event sequence/tick are monotonic and bounded.
	var random := RandomNumberGenerator.new()
	random.seed = 4321
	var roll := CombatRules.roll_damage(CombatRules.attack_profile("light"), random)
	random.seed = 4321
	assert(roll == CombatRules.roll_damage(CombatRules.attack_profile("light"), random))
	for i in range(300): fighter.journal.record("test")
	assert(fighter.journal.events.size() == 256)
	assert(fighter.journal.events[255].seq > fighter.journal.events[0].seq)
	# Single-player posture finisher takes one heart immediately, preserves stocks and resumes combat.
	reset_pair()
	foe.begin_stagger()
	var stock_before := session.available_item("vitality_flask")
	assert(scene.try_posture_execution())
	assert(foe.hearts == 2 and scene.game_over)
	await create_timer(1.05).timeout
	assert(foe.hearts == 2 and scene.deathblow_active)
	await create_timer(1.5).timeout
	assert(not scene.game_over and not foe.combat_locked and foe.hp == 1000 and foe.posture == 0)
	assert(is_zero_approx(foe.visual.rotation.x) and foe.visual.position.is_equal_approx(Vector3.ZERO))
	assert(session.available_item("vitality_flask") == stock_before)
	foe.hearts = 1
	foe.begin_stagger()
	assert(scene.try_posture_execution())
	await create_timer(2.6).timeout
	assert(scene.game_over and scene.deathblow_finished and foe.hearts == 0)
	# Real menus contain working saved equipment controls.
	scene.queue_free()
	await process_frame
	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	menu.show_supplies()
	await process_frame
	assert(menu.page == "supplies")
	menu.show_equipment()
	await process_frame
	var selects: Array = menu.find_children("*", "OptionButton", true, false)
	assert(selects.size() == 5)
	selects[1].item_selected.emit(0)
	await process_frame
	assert(progress.data.art_slots[1] == "")
	if DisplayServer.get_name() != "headless":
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-equipment.png")
	menu.queue_free()
	await process_frame
	# Upgrades affect actual campaign fighters and their bars, not PvP/test stats.
	session.mode = "campaign"
	session.stage_id = 1
	scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.enemy.set_physics_process(false)
	assert(scene.player.max_hp == 1025 and scene.player.max_posture == 820)
	scene.update_combat_panels(0)
	assert(scene.combat_panels[0].health.max_value == 1025)
	if DisplayServer.get_name() != "headless":
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-skills-arena.png")
	scene.queue_free()
	await process_frame
	cleanup(progress.save_path)
	progress.save_path = original_path
	progress.data = original_data
	progress.load_error = original_error
	print("PASS: input remap/mouse ownership, save migration/store/loadouts/upgrades, replay-safe stock/caps/reconnect, volumes/aerial/sweeps/grabs/jump counter, five Arts/resource checks, buffs/casts/expiry, posture-heart finishers, equipment UI")
	quit()
