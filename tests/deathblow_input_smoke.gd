extends SceneTree

var scene: Node3D

func _initialize() -> void:
	create_timer(35).timeout.connect(func(): quit(1))
	call_deferred("check")

func prepare() -> void:
	scene.arena_index = 4
	scene.switch_arena()
	scene.player.set_physics_process(false)
	scene.enemy.set_physics_process(false)
	scene.player.position = Vector3(0, 0.1, 0)
	scene.enemy.position = Vector3(0, 0.1, -2)
	scene.enemy.begin_stagger()
	scene.enemy.anim_player.advance(0.4)
	scene.update_camera(0)
	scene.update_skill_controls()
	scene.update_deathblow_marker()

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
	scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	await physics_frame
	prepare()
	var buttons := scene.find_children("*", "Control", true, false).filter(func(node): return node is CombatButton)
	assert(buttons.any(func(button): return button.text == "ATTACK" or button.text == "FINISH"))
	assert(buttons.any(func(button): return button.text == "DEFLECT"))
	assert(not buttons.any(func(button): return button.text == "HEAVY"))
	# Reproduce the posture-breaking attack still being in recovery.
	scene.player.attack_left = 0.35
	scene.player.attack_done = true
	assert(not scene.player.journal.can_act(scene.player))
	scene.begin_player_light("key")
	assert(scene.deathblow_active and not scene.player.light_pending)
	prepare()
	# A short hit reaction buffers the press, then starts when control returns.
	scene.player.reaction_left = 0.12
	assert(scene.request_posture_execution() and not scene.deathblow_active)
	scene._process(0.05)
	assert(not scene.deathblow_active)
	scene.player.reaction_left = 0
	scene._process(0.05)
	assert(scene.deathblow_active)
	prepare()
	scene.player.reaction_left = 0.7
	assert(scene.request_posture_execution())
	scene._process(0.5)
	scene.player.reaction_left = 0
	scene._process(0.01)
	assert(not scene.deathblow_active and scene.execution_buffer == 0)
	# Still respects reach, walls, player stagger and window expiry.
	prepare()
	scene.player.position.x = 8
	assert(not scene.request_posture_execution())
	scene.player.position.x = 0
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(2, 3, 0.2)
	wall.position = Vector3(0, 1, -1)
	wall.add_child(shape)
	scene.add_child(wall)
	await physics_frame
	assert(not scene.request_posture_execution())
	wall.queue_free()
	await physics_frame
	scene.player.stagger_left = 1
	assert(not scene.try_posture_execution())
	scene.player.stagger_left = 0
	scene.enemy.stagger_left = 0
	assert(not scene.request_posture_execution())
	# Real screen touch on the marker must consume the attack input.
	prepare()
	await process_frame
	var touch := InputEventScreenTouch.new()
	touch.index = 5
	touch.position = scene.deathblow_marker.global_position + scene.deathblow_marker.size * 0.5
	touch.pressed = true
	Input.parse_input_event(touch)
	await process_frame
	assert(scene.deathblow_active and not scene.player.light_pending)
	touch = touch.duplicate()
	touch.pressed = false
	Input.parse_input_event(touch)
	# Real GUI mouse click, rather than manually emitting activated.
	prepare()
	await process_frame
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = scene.deathblow_marker.global_position + scene.deathblow_marker.size * 0.5
	mouse.pressed = true
	Input.parse_input_event(mouse)
	await process_frame
	assert(scene.deathblow_active and not scene.player.light_pending)
	mouse = mouse.duplicate()
	mouse.pressed = false
	Input.parse_input_event(mouse)
	scene.queue_free()
	await process_frame
	print("PASS: posture-break recovery finisher, buffered/expired inputs, reach/wall/stagger/window rules, real touch/mouse marker activation and Attack/Deflect controls")
	quit()
