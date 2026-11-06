extends SceneTree

func _initialize() -> void:
	create_timer(50).timeout.connect(func(): quit(1))
	call_deferred("check")

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-presentation-" + label + ".png")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	var prefs := GamePreferences.current()
	var previous := prefs.data.duplicate(true)
	prefs.data = prefs.defaults()
	prefs.data.pause_unfocused = false
	# Migrate an older binding file without resetting customized controls.
	var legacy := GamePreferences.KEYS.duplicate()
	legacy.erase("lock_on")
	legacy.jump = KEY_TAB
	legacy.dash = KEY_C
	var config := ConfigFile.new()
	config.set_value("settings", "bindings", legacy)
	var migration_path := "user://camera_migration_%d.cfg" % OS.get_process_id()
	assert(config.save(migration_path) == OK)
	var migrated := GamePreferences.new()
	migrated.save_path = migration_path
	root.add_child(migrated)
	assert(migrated.key("jump") == KEY_TAB and migrated.key("dash") == KEY_C)
	assert(migrated.key("lock_on") == KEY_V)
	migrated.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(migration_path))
	var session := GameSession.current()
	session.mode = "test"
	var arena = load("res://scenes/Main.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.encounter_mechanics.set_process(false)
	var player: Fighter = arena.player
	var enemy: Fighter = arena.enemy
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	enemy.ai_style = "training"
	player.position = Vector3(0, 0.1, 0)
	enemy.position = Vector3(0, 0.1, -2)
	player.visual.rotation.y = 0
	enemy.visual.rotation.y = PI
	await physics_frame
	arena.update_camera(0)
	assert(arena.lock_on and arena.camera.position.y > player.position.y + 3.2)
	var touch := InputEventScreenTouch.new()
	touch.index = 4
	touch.position = arena.lock_button.global_position + arena.lock_button.size * 0.5
	touch.pressed = true
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	assert(not arena.lock_on and not player.target_locked)
	touch = touch.duplicate()
	touch.pressed = false
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	var yaw: float = arena.camera_yaw
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_MIDDLE
	mouse.position = Vector2(750, 230)
	mouse.pressed = true
	Input.parse_input_event(mouse)
	var motion := InputEventMouseMotion.new()
	motion.position = mouse.position
	motion.relative = Vector2(80, 25)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	assert(not is_equal_approx(yaw, arena.camera_yaw))
	mouse = mouse.duplicate()
	mouse.pressed = false
	Input.parse_input_event(mouse)
	# Dragging unused right-side space orbits without activating attack/guard.
	yaw = arena.camera_yaw
	touch = InputEventScreenTouch.new()
	touch.index = 6
	touch.position = Vector2(800, 230)
	touch.pressed = true
	Input.parse_input_event(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 6
	drag.position = Vector2(850, 240)
	drag.relative = Vector2(50, 10)
	Input.parse_input_event(drag)
	Input.flush_buffered_events()
	assert(not is_equal_approx(yaw, arena.camera_yaw) and not player.light_pending)
	touch = touch.duplicate()
	touch.pressed = false
	Input.parse_input_event(touch)
	arena.update_camera(0)
	await capture("free-camera")
	var key := InputEventKey.new()
	key.keycode = prefs.key("lock_on")
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	assert(arena.lock_on and player.target_locked)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	arena.update_camera(0)
	player.receive_attack({"hp": 35.0, "posture": 0.0}, "light", enemy)
	enemy.receive_attack({"hp": 45.0, "posture": 0.0}, "light", player)
	arena._on_struck(enemy, "DEFLECT")
	assert(arena.combat_notices.entries.back().adverse)
	assert(arena.combat_notices.entries.back().actor == player)
	assert(arena.combat_notices.entries.back().label.text == "ATTACK DEFLECTED")
	var received: Dictionary = arena.combat_notices.entries[0]
	var dealt: Dictionary = arena.combat_notices.entries[1]
	assert(received.adverse and not dealt.adverse)
	assert(received.label.get_theme_color("font_color").r > received.label.get_theme_color("font_color").g * 2)
	arena.combat_notices._process(0)
	assert(received.label.position.y > arena.camera.unproject_position(player.position + Vector3.UP * 1.5).y)
	var sprays: Array = arena.find_children("BloodSpray*", "CPUParticles3D", true, false)
	assert(sprays.size() >= 2 and sprays[0].amount >= 42)
	CombatEffects.burst(arena, enemy.position + Vector3.UP * 1.6, "DEFLECT")
	var clashes: Array = arena.find_children("ClashParticles*", "CPUParticles3D", true, false)
	assert(clashes.size() > 0 and clashes[0].amount >= 58)
	await create_timer(0.12).timeout
	await capture("blood-notices-clash")
	var font: Font = load("res://assets/fonts/PerilGlyph.ttf")
	for pair in [["grab", "GRAB"], ["sweep", "SWEEP"], ["thrust", "THRUST"], ["spin", "SPIN"]]:
		enemy.reset_for_practice()
		enemy.ai_style = "training"
		enemy.position = Vector3(0, 0.1, -2)
		enemy.start_attack(pair[0])
		arena.update_peril_warning(0)
		var glyph := CombatRules.warning_glyph(pair[1])
		assert(arena.peril_symbol.text == glyph and font.has_char(glyph.unicode_at(0)))
		enemy.attack_impact_left = 0.19
		enemy._physics_process(0)
		assert(enemy.katana_model.find_children("PerilWeaponGlint*", "Sprite3D", true, false).size() > 0)
		assert(arena.peril_symbol.get_theme_color("font_color").r > 0.8)
		await capture(pair[0] + "-warning")
	arena.encounter_mechanics.mark_lightning()
	arena.update_peril_warning(0)
	assert(arena.peril_symbol.text == CombatRules.warning_glyph("SHOCK"))
	assert(font.has_char(CombatRules.warning_glyph("SHOCK").unicode_at(0)))
	await capture("shock-warning")
	for actor: Fighter in [player, enemy]:
		actor.reset_for_practice()
		actor.begin_stagger()
		for frame in range(6): actor.anim_player.advance(1.0 / 60)
		var body := actor.visual.get_node("UpperBody") as Node3D
		assert(body.position.y > 0.55 and body.position.y < 1.0)
		actor.anim_player.advance(0.35)
		assert(body.position.y < 0.6)
		actor.stagger_left = 0.01
		actor._physics_process(0.02)
		assert(actor.anim_player.current_animation == "stagger_recover")
		actor.anim_player.advance(0.1)
		assert(body.position.y > 0.52 and body.position.y < 1)
		actor.begin_guard()
		assert(actor.anim_player.current_animation == "stagger_recover")
		if actor == enemy:
			actor.ai_style = "novice"
			actor.ai_defense_left = 0
			var serial := actor.attack_serial
			actor.think(0.1)
			assert(actor.attack_serial == serial and actor.move_axis == Vector2.ZERO)
		actor.anim_player.advance(0.28)
		assert(is_equal_approx(body.position.y, 1.0))
	for id in SkillCatalog.ARTS:
		player.reset_for_practice()
		player.focus = 100
		session.art_slots = [id, "", ""]
		assert(player.activate_art(id))
		assert(player.anim_player.current_animation == SkillCatalog.ARTS[id].animation)
		player.anim_player.advance(0.12)
		await capture(id + "-art")
	assert(player.base_character.garments.mesh.get_surface_count() == 8)
	assert(player.base_character.garments.skin != null)
	prefs.data = previous
	arena.queue_free()
	await process_frame
	print("PASS: touch/keyboard lock toggle, mouse orbit, raised lock camera, red lower player notices, upper enemy damage, larger blood/clash, five red glyphs/font, weapon glints, smooth kneel/recovery, five Art clips and separate skinned outfit")
	quit()

