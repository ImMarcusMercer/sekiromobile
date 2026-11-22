# Run: godot --headless --path . --script res://tests/combat_smoke.gd
extends SceneTree

func _initialize() -> void:
 create_timer(12.0).timeout.connect(func(): quit(1))
 call_deferred("check")

func touch(index: int, point: Vector2, down: bool) -> void:
 var event := InputEventScreenTouch.new()
 event.index = index
 event.position = point
 event.pressed = down
 Input.parse_input_event(event)

func check() -> void:
 preload("res://tests/oath_test_fixture.gd").isolate("combat")
 root.size = Vector2i(1280, 720)
 root.content_scale_size = Vector2i(1280, 720)
 var scene = load("res://scenes/Main.tscn").instantiate()
 root.add_child(scene)
 scene.enemy.set_physics_process(false)
 await process_frame
 await process_frame
 assert(scene.camera.global_position.distance_to(scene.player.global_position) < 7.0)
 scene.player.hp = 720
 scene.player.posture = 400
 scene.player.focus = 65
 scene.enemy.posture = 580
 scene.update_combat_panels(0.0)
 var stick = scene.joystick
 var base: Vector2 = stick.global_position + stick.size * 0.5
 touch(0, base + Vector2(40, 0), true)
 await process_frame
 assert(stick.value.x > 0.6)
 var buttons = scene.find_children("*", "Control", true, false).filter(func(n): return n is CombatButton)
 var guard_buttons = buttons.filter(func(n): return n.text == "DEFLECT")
 assert(guard_buttons.size() == 1)
 var guard = guard_buttons[0]
 assert(not guard._has_point(Vector2.ZERO))
 touch(1, guard.global_position + guard.size * 0.5, true)
 await process_frame
 assert(scene.player.guarding)
 assert(stick.value.x > 0.6)
 touch(1, guard.global_position + guard.size * 0.5, false)
 touch(0, base, false)
 await process_frame
 assert(not scene.player.guarding)
 assert(stick.value == Vector2.ZERO)
 scene.player.reset_for_practice()
 scene.player.posture = 799
 scene.player.receive_attack({"hp": 20.0, "posture": 40.0})
 assert(scene.player.stagger_left > 0.0)
 assert(scene.player.hearts == 3)
 assert(scene.player.posture == CombatRules.MAX_POSTURE)
 scene.player.start_attack("heavy")
 scene.player.begin_guard()
 assert(scene.player.attack_left == 0.0 and not scene.player.guarding)
 var remaining = scene.player.stagger_left
 scene.player.receive_attack({"hp": 20.0, "posture": 40.0})
 assert(scene.player.stagger_left == remaining)
 assert(scene.player.hp == 960)
 await create_timer(0.25).timeout
 await create_timer(2.0).timeout
 assert(scene.player.stagger_left == 0.0 and scene.player.posture == 0.0)
 scene.player.start_attack("light")
 assert(scene.player.attack_left > 0.0)
 scene.player.reset_for_practice()
 scene.player.begin_guard()
 scene.player.deflect_left = 0.0
 scene.player.posture = 799
 scene.player.receive_attack({"hp": 20.0, "posture": 40.0})
 assert(scene.player.stagger_left > 0.0)
 scene.switch_arena()
 assert(scene.player.stagger_left == 0.0)
 scene.player.hp = 1
 scene.player.receive_attack({"hp": 20.0, "posture": 40.0})
 assert(scene.player.hearts == 2)
 scene.switch_arena()
 scene.player.global_position = Vector3(0, 0.2, 0)
 scene.enemy.global_position = Vector3(0, 0.2, -2)
 scene.player.visual.rotation.y = 0.0
 scene.enemy.begin_guard()
 scene.player.posture = 799.0
 scene.player.resolve_attack()
 assert(scene.player.stagger_left > 0.0)
 assert(scene.player.hearts == 3)
 scene.player.hp = 1.0
 scene.player.receive_attack({"hp": 20.0, "posture": 40.0})
 assert(scene.player.hearts == 2 and scene.player.stagger_left == 0.0)
 for i in range(3):
  scene.switch_arena()
  await process_frame
 print("PASS: close camera, simultaneous joystick + guard, circular hit area, stagger lockout/recovery/vulnerability, HP heart loss, all arenas")
 CombatAudio.stop_effects()
 scene.queue_free()
 await process_frame
 await create_timer(0.12).timeout
 quit()
