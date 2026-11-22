extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	var prefs := GamePreferences.current()
	var original := prefs.data.duplicate(true)
	var original_path := prefs.save_path
	prefs.save_path = "user://touch_test_%d.cfg" % OS.get_process_id()
	assert(prefs.set_option("touch_scale", 1.4) == OK)
	assert(prefs.set_option("touch_opacity", 0.5) == OK)
	assert(prefs.set_option("joystick_deadzone", 0.3) == OK)
	assert(prefs.set_option("touch_scale", NAN) == ERR_INVALID_PARAMETER)
	assert(prefs.set_option("touch_opacity", 0) == ERR_INVALID_PARAMETER)
	assert(prefs.set_option("button_layout", {"attack": Vector2(1, 1), "joystick": Vector2.ZERO}) == OK)
	prefs.load_settings()
	assert(is_equal_approx(prefs.data.touch_scale, 1.4))
	assert(prefs.data.button_layout.attack == Vector2.ONE)
	for canvas in [Vector2(1280,720), Vector2(1560,720), Vector2(1706,720), Vector2(1280,960)]:
		var pixels: Vector2 = canvas * 1.5
		var safe := ControlLayout.logical_safe_rect(canvas, pixels, Rect2(90, 0, pixels.x - 90, pixels.y - 40), 16)
		assert(is_equal_approx(safe.position.x, 76))
		for scale_value in [0.75, 1.0, 1.4]:
			prefs.data.touch_scale = scale_value
			for id in ControlLayout.BUTTONS:
				var point := ControlLayout.position_for(id, canvas, prefs.data.button_layout, safe)
				assert(safe.encloses(Rect2(point, ControlLayout.dimensions_for(id))))
	var stick := DuelJoystick.new()
	stick.size = ControlLayout.dimensions_for("joystick")
	root.add_child(stick)
	stick.update_value(stick.size * 0.5 + Vector2(10, 0))
	assert(stick.value == Vector2.ZERO)
	stick.update_value(stick.size * 0.5 + Vector2(200, 0))
	assert(stick.value == Vector2.RIGHT)
	stick.release()
	assert(stick.value == Vector2.ZERO)
	var editor := ButtonMappingEditor.new()
	root.add_child(editor)
	assert(editor.handles.attack.size.is_equal_approx(ControlLayout.dimensions_for("attack")))
	var prior_size: Vector2 = editor.handles.attack.size
	editor.select_control("attack")
	editor.resize_selected(1.5)
	assert(editor.handles.attack.size.is_equal_approx(prior_size * 1.5))
	assert(not prefs.data.button_scales.has("attack"), "Preview resize must not change saved settings")
	editor.select_control("pause")
	editor.resize_selected(1.25)
	assert(editor.handles.pause.size.is_equal_approx(Vector2(100,40)))
	assert(prefs.set_option("button_scales", {"attack":NAN}) == ERR_INVALID_PARAMETER)
	assert(prefs.set_option("button_scales", {"bad_id":1.0}) == ERR_INVALID_PARAMETER)
	assert(prefs.set_option("button_scales", {"attack":1.5}) == OK)
	prefs.load_settings()
	assert(prefs.data.button_scales.attack == 1.5)
	assert(ControlLayout.dimensions_for("attack").is_equal_approx(prior_size * 1.5))
	editor.handles.attack.place(Vector2(9999,9999))
	assert(root.get_visible_rect().encloses(editor.handles.attack.get_rect()))
	editor.save_layout()
	prefs.load_settings()
	assert(prefs.data.button_scales.attack == 1.5 and prefs.data.button_scales.pause == 1.25)
	assert(prefs.data.button_layout.has("attack"))
	var live_pause := Button.new()
	live_pause.text = "PAUSE"
	live_pause.set_meta("layout_id","pause")
	root.add_child(live_pause)
	ControlLayout.apply(root)
	assert(live_pause.size.is_equal_approx(ControlLayout.dimensions_for("pause")))
	prefs.data.button_scales.pause = .6
	ControlLayout.apply(root)
	assert(live_pause.size.is_equal_approx(ControlLayout.dimensions_for("pause")),"Live menu buttons must shrink as well as their editor previews")
	live_pause.queue_free()
	editor.queue_free()
	stick.queue_free()
	await process_frame
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs.save_path))
	prefs.save_path = original_path
	prefs.data = original
	print("PASS: touch settings persistence, invalid values, notch/gesture conversion, layouts at four ratios and three sizes, joystick dead zone, mapping bounds")
	quit()
