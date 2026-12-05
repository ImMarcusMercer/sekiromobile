extends SceneTree

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	check.call_deferred()

func settle() -> void:
	for frame in range(4): await process_frame

func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	send(event)

func drag(index: int, point: Vector2, movement: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	event.relative = movement
	send(event)

func mouse(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	send(event)

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_rotation")
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	assert(change_scene_to_file(GameSession.MENU_SCENE) == OK)
	await settle()
	var menu = current_scene
	var point := Vector2(980,350)
	var original: float = menu.hero.rotation.y
	touch(0,point,true)
	assert(menu.showcase_pointer == 0)
	drag(1,point+Vector2(100,0),Vector2(100,0))
	assert(is_equal_approx(menu.hero.rotation.y,original),"Other fingers cannot rotate the preview")
	var sword_local: Vector3 = menu.hero.to_local(menu.hero.sword_pivot.global_position)
	drag(0,point+Vector2(160,0),Vector2(160,0))
	assert(is_equal_approx(angle_difference(original,menu.hero.rotation.y),PI*.5))
	assert(menu.hero.to_local(menu.hero.sword_pivot.global_position).distance_to(sword_local) < .001)
	touch(0,Vector2(20,20),false)
	assert(menu.showcase_pointer == -1,"Release outside the portrait must end the gesture")
	var turned: float = menu.hero.rotation.y
	drag(0,point,Vector2(100,0))
	assert(is_equal_approx(menu.hero.rotation.y,turned))
	touch(0,Vector2(200,350),true)
	assert(menu.showcase_pointer == -1,"Menu touches must not start model rotation")
	touch(0,Vector2(200,350),false)
	menu.show_main()
	await settle()
	# Activating a menu row can rebuild the preview and restore its cinematic
	# angle. Measure the new mouse gesture relative to that current angle.
	var mouse_start: float = menu.hero.rotation.y
	mouse(point,true)
	assert(menu.showcase_pointer == -2)
	var motion := InputEventMouseMotion.new()
	motion.position = point-Vector2(160,0)
	motion.relative = Vector2(-160,0)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	send(motion)
	assert(is_equal_approx(angle_difference(mouse_start,menu.hero.rotation.y),-PI*.5))
	mouse(Vector2(20,20),false)
	assert(menu.showcase_pointer == -1)
	# Both shipped player models use the same whole-character rotation.
	var progress := PlayerProgress.current()
	progress.data.credits = 300
	assert(progress.purchase_character("samurai") == OK)
	await settle()
	assert(menu.hero.base_character_model == "samurai")
	touch(2,point,true)
	drag(2,point,Vector2(240,0))
	assert(menu.showcase_pointer == 2)
	menu.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(menu.showcase_pointer == -1)
	touch(2,point,false)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://builds/validation/menu-model-rotated.png")
	print("PASS menu rotation: mouse/touch, finger ownership, drag direction, release outside, menu isolation, focus cancellation, sword attachment and Samurai")
	quit()
