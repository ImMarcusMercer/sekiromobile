class_name SettingsPanel
extends VBoxContainer

var section := ""
var list: VBoxContainer

func _ready() -> void:
	custom_minimum_size = Vector2(420, 240)
	if not GamePreferences.current().binding_finished.is_connected(build): GamePreferences.current().binding_finished.connect(build)
	build()

func button(text: String, action: Callable, icon := "settings") -> Button:
	var control := Button.new()
	control.text = text
	control.icon = UIIcons.get_icon(icon)
	control.expand_icon = true
	control.add_theme_constant_override("icon_max_width", 22)
	control.add_theme_constant_override("h_separation", 12)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.custom_minimum_size = Vector2(390, 36)
	list.add_child(control)
	control.pressed.connect(action)
	return control

func label(text: String) -> Label:
	var control := Label.new()
	control.text = text
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control.custom_minimum_size.x = 390
	control.add_theme_font_size_override("font_size", 14)
	list.add_child(control)
	return control

func toggle(key: String, caption: String) -> void:
	var control := CheckButton.new()
	control.text = caption
	control.button_pressed = GamePreferences.current().data[key]
	list.add_child(control)
	control.toggled.connect(func(value):
		if GamePreferences.current().set_option(key, value) != OK: control.set_pressed_no_signal(not value)
	)

func slider(key: String, caption: String, minimum: float, maximum: float, step: float) -> void:
	var title := label(caption)
	var control := HSlider.new()
	control.custom_minimum_size = Vector2(390, 28)
	control.min_value = minimum
	control.max_value = maximum
	control.step = step
	control.value = GamePreferences.current().data[key]
	list.add_child(control)
	control.value_changed.connect(func(value):
		if GamePreferences.current().set_option(key, value) != OK: title.text = "Could not save this setting."
	)

func open_section(id: String) -> void:
	section = id
	build()

func navigate_back() -> bool:
	if section.is_empty(): return false
	open_section("")
	return true

func open_mapping() -> void:
	get_tree().root.add_child(ButtonMappingEditor.new())

func build() -> void:
	for child in get_children(): remove_child(child); child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(420, 224 if section.is_empty() else 200)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if section.is_empty():
		for data in [["Sound", "sound"], ["Controls", "controls"], ["Button Mapping", "mapping"], ["Camera", "camera"], ["Accessibility", "accessibility"]]:
			if data[1] == "mapping": button(data[0], open_mapping, data[1])
			else: button(data[0], func(): open_section(data[1]), data[1])
		return
	label(section.replace("_", " ").to_upper())
	match section:
		"sound":
			toggle("enable_sound", "Enable Sound")
			toggle("muted", "Mute combat effects only")
			slider("sfx_volume", "Effects volume", 0, 1, 0.05)
		"camera":
			slider("camera_distance", "Camera distance", 3.5, 8, 0.1)
			slider("camera_sensitivity", "Free-camera sensitivity", 0.3, 2, 0.1)
			toggle("invert_camera_y", "Invert vertical camera movement")
			toggle("reduced_motion", "Reduce camera shake and warning motion")
		"controls":
			list.add_child(ControlsReference.new())
			button("Keyboard bindings", func(): open_section("bindings"), "controls")
			button("Show controls tutorial next time", func():
				if GamePreferences.current().set_option("controls_tutorial_dismissed", false) == OK: GameSession.current().controls_tutorial_shown = false
			, "controls")
		"bindings":
			label("Choose an action, then press a key. Esc cancels. Duplicate keys swap places.")
			for action in GamePreferences.KEYS:
				var control := button("%s: %s" % [str(action).replace("_", " ").capitalize(), OS.get_keycode_string(GamePreferences.current().key(action))], func(): GamePreferences.current().capture_action = action, "controls")
				control.pressed.connect(func(): control.text = "Press a key / Esc cancels")
		"accessibility":
			toggle("high_contrast", "High contrast combat bars")
			toggle("pause_unfocused", "Pause when window loses focus")
			button("Restore default settings", func():
				if GamePreferences.current().commit(GamePreferences.current().defaults()) == OK: build()
			)
	var back := button("Back to settings", func(): open_section(""), "back")
	list.remove_child(back)
	add_child(back)
