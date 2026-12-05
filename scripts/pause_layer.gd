class_name PauseLayer
extends CanvasLayer

var match_scene: Node3D
var panel: PanelContainer
var rows: VBoxContainer
var page := "pause"
var settings: SettingsPanel
var tutorial_checkbox: CheckBox
var confirmation: ConfirmationDialog

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.03, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	panel = PanelContainer.new()
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -280
	panel.offset_bottom = 280
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#142126")
	style.border_color = Color("#a28b60")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	panel.add_child(rows)
	confirmation = ConfirmationDialog.new()
	confirmation.theme = UITheme.dialog()
	confirmation.title = "Confirm"
	confirmation.ok_button_text = "Continue"
	add_child(confirmation)
	show_pause()
	hide()

func button(title: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = title
	control.icon = UIIcons.for_label(title)
	control.expand_icon = true
	control.add_theme_constant_override("icon_max_width", 22)
	control.add_theme_constant_override("h_separation", 14)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.custom_minimum_size = Vector2(520, 40)
	rows.add_child(control)
	control.pressed.connect(action)
	return control

func clear() -> void:
	settings = null
	for child in rows.get_children(): rows.remove_child(child); child.queue_free()

func heading(title: String, subtitle := "") -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_override("font", preload("res://assets/fonts/Cinzel.ttf"))
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("#e4cf9e"))
	rows.add_child(label)
	if not subtitle.is_empty():
		var detail := Label.new()
		detail.text = subtitle
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.custom_minimum_size.x = 500
		detail.add_theme_font_size_override("font_size", 14)
		rows.add_child(detail)

func focus_first() -> void:
	for child in rows.get_children():
		if child is Button: child.grab_focus(); return

func confirm_action(text: String, action: Callable) -> void:
	for connection in confirmation.confirmed.get_connections(): confirmation.confirmed.disconnect(connection.callable)
	confirmation.dialog_text = text
	confirmation.confirmed.connect(action, CONNECT_ONE_SHOT)
	confirmation.popup_centered(Vector2i(400, 150))

func show_pause() -> void:
	page = "pause"
	clear()
	heading("PAUSED", str(match_scene.encounter.get("title", match_scene.arena_label.text)) + " / " + match_scene.enemy.name)
	button("Resume", func(): set_paused(false))
	button("Controls", show_help)
	button("Options", show_settings)
	button("Button Mapping", func(): get_tree().root.add_child(ButtonMappingEditor.new()))
	button("Restart attempt", func(): confirm_action("Restart this attempt?", func(): set_paused(false); match_scene.restart_attempt()))
	button("Main Menu", func(): confirm_action("Leave this attempt and return to the main menu?", func(): set_paused(false); GameSession.current().open_menu()))
	focus_first()

func show_settings() -> void:
	page = "settings"
	clear()
	heading("OPTIONS")
	settings = SettingsPanel.new()
	rows.add_child(settings)
	button("Back", show_pause)
	focus_first()

func controls_content() -> void:
	var scroll := MenuScroll.new()
	scroll.custom_minimum_size = Vector2(520, 290)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(scroll)
	var reference := ControlsReference.new()
	reference.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(reference)

func show_help() -> void:
	page = "help"
	clear()
	heading("CONTROLS", "Your buttons and their functions")
	controls_content()
	button("Back", show_pause)
	focus_first()

func show_intro() -> void:
	set_paused(true)
	GameSession.current().controls_tutorial_shown = true
	page = "intro"
	clear()
	heading("READY YOUR BLADE", "A quick look at the controls. You can revisit these in Options > Controls.")
	controls_content()
	tutorial_checkbox = CheckBox.new()
	tutorial_checkbox.text = "Do not show again"
	tutorial_checkbox.add_theme_icon_override("unchecked", load("res://assets/ui/icons/checkbox_off.svg"))
	tutorial_checkbox.add_theme_icon_override("checked", load("res://assets/ui/icons/checkbox_on.svg"))
	rows.add_child(tutorial_checkbox)
	tutorial_checkbox.toggled.connect(func(value):
		if not value: return
		if GamePreferences.current().set_option("controls_tutorial_dismissed", true) == OK: set_paused(false)
		else: tutorial_checkbox.set_pressed_no_signal(false)
	)
	button("Continue", func(): set_paused(false)).grab_focus()

func set_paused(value: bool) -> void:
	if value and visible and get_tree().paused: return
	GamePreferences.current().capture_action = ""
	if value:
		match_scene.release_combat_inputs()
		CombatAudio.stop_effects()
		show_pause()
	visible = value
	get_tree().paused = value

func _input(event: InputEvent) -> void:
	if is_instance_valid(match_scene) and bool(match_scene.get("results_started")): return
	if not GamePreferences.current().capture_action.is_empty(): return
	var pause_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	var pause_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	if pause_key or pause_pad:
		if confirmation.visible: confirmation.hide()
		elif get_tree().paused and page == "settings":
			if settings == null or not settings.navigate_back(): show_pause()
		elif get_tree().paused and page == "help": show_pause()
		else: set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
