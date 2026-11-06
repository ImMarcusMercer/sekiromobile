extends SceneTree

var jumps := 0

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	call_deferred("check")

func settle() -> void:
	await process_frame
	await process_frame

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := PlayerProgress.current()
	var original_path := progress.save_path
	var original_data := progress.data.duplicate(true)
	var original_error := progress.load_error
	progress.save_path = "user://jump_heal_smoke_%d.json" % OS.get_process_id()
	progress.load_profile()
	assert(GameSession.current().start_duel(0, true) == OK)
	await settle()
	var scene = current_scene
	scene.enemy.set_physics_process(false)
	scene.player.jumped.connect(func(): jumps += 1)
	await create_timer(0.25).timeout
	assert(scene.player.is_on_floor())
	var start_y: float = scene.player.global_position.y
	key(KEY_SPACE)
	await create_timer(0.22).timeout
	assert(scene.player.global_position.y > start_y + 0.8 and jumps == 1)
	key(KEY_SPACE)
	await create_timer(0.8).timeout
	assert(scene.player.is_on_floor() and jumps == 1)
	var jump_button: CombatButton
	for control in scene.find_children("*", "Control", true, false):
		if control is CombatButton and control.text == "JUMP": jump_button = control
	assert(jump_button != null)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = jump_button.global_position + jump_button.size * 0.5
	touch.pressed = true
	Input.parse_input_event(touch)
	touch = touch.duplicate()
	touch.pressed = false
	Input.parse_input_event(touch)
	await create_timer(0.2).timeout
	assert(jumps == 2 and not scene.player.is_on_floor())
	await create_timer(0.7).timeout
	scene.player.begin_stagger()
	assert(not scene.player.request_jump())
	scene.player.reset_for_practice()
	scene.player.hp = 500
	var session := GameSession.current()
	assert(session.available_item("vitality_flask") == GameSession.PRACTICE_FLASKS)
	key(KEY_E)
	await create_timer(0.25).timeout
	assert(scene.player.healing_left > 0)
	scene.player.receive_attack({"hp": 20.0, "posture": 20.0})
	assert(scene.player.healing_left == 0.0)
	assert(session.available_item("vitality_flask") == GameSession.PRACTICE_FLASKS)
	await create_timer(0.4).timeout
	assert(scene.player.begin_heal())
	await create_timer(1.35).timeout
	assert(scene.player.hp >= 660 and scene.player.hp <= 700)
	assert(session.available_item("vitality_flask") == GameSession.PRACTICE_FLASKS - 1)
	assert(progress.item_count("vitality_flask") == 0)
	scene.player.hp = 1
	scene.player.receive_attack({"hp": 20.0, "posture": 20.0})
	assert(scene.player.hearts == 2 and session.available_item("vitality_flask") == 1)
	# Persistent-mode healing spends owned stock; neither retries nor heart loss refill it.
	assert(session.start_duel(0, false) == OK)
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	scene.player.hp = 500
	assert(not scene.player.begin_heal())
	assert(progress.complete_stage(1, 2).error == OK)
	assert(progress.purchase_flask() == OK)
	assert(scene.player.begin_heal())
	await create_timer(1.35).timeout
	assert(progress.item_count("vitality_flask") == 0 and scene.player.hp >= 680)
	assert(reload_current_scene() == OK)
	await settle()
	scene = current_scene
	scene.enemy.set_physics_process(false)
	scene.player.hp = 500
	assert(not scene.player.begin_heal())
	assert(progress.purchase_flask() == OK)
	var test_path := progress.save_path
	progress.save_path = "user://absent_heal_smoke_%d/profile.json" % OS.get_process_id()
	assert(scene.player.begin_heal())
	await create_timer(1.35).timeout
	assert(scene.player.hp == 500 and progress.item_count("vitality_flask") == 1)
	assert(scene.status.text.begins_with("SAVE FAILED"))
	scene.player.posture = 400
	scene.player.recovery_wait = 1.5
	scene.player.begin_guard()
	await create_timer(0.38).timeout
	assert(scene.player.posture == 400)
	await create_timer(0.2).timeout
	assert(scene.player.posture < 400)
	progress.save_path = test_path
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + suffix))
	progress.save_path = original_path
	progress.data = original_data
	progress.load_error = original_error
	CombatAudio.stop_effects()
	scene.queue_free()
	await process_frame
	await create_timer(0.12).timeout
	print("PASS: keyboard/touch jump, landing/no double jump, stagger lockout, heal interruption, temporary/persistent stock, no refill, failed-save protection, guard recovery")
	quit()
