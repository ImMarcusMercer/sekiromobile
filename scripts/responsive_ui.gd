extends Node

var queued := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(schedule)
	get_tree().node_added.connect(func(_node): schedule())
	schedule()

func schedule() -> void:
	if queued: return
	queued = true
	refresh.call_deferred()

func refresh() -> void:
	queued = false
	# canvas_items already scales the entire UI with window resolution. Adjust
	# density only for changes in available logical space, avoiding double scaling.
	var available := get_viewport().get_visible_rect().size
	var factor := clampf(minf(available.x / 1280.0, available.y / 720.0), 0.9, 1.2)
	for control in get_tree().root.find_children("*", "Control", true, false):
		if not is_menu_control(control): continue
		if control is Label or control is BaseButton or control is LineEdit:
			if not control.has_meta("responsive_font"):
				control.set_meta("responsive_font", control.get_theme_font_size("font_size"))
			var base: int = control.get_meta("responsive_font")
			control.add_theme_font_size_override("font_size", maxi(12, roundi(base * factor)))
		if control is Button:
			if not control.has_meta("responsive_icon"):
				control.set_meta("responsive_icon", maxi(22, control.get_theme_constant("icon_max_width")))
			control.add_theme_constant_override("icon_max_width", roundi(int(control.get_meta("responsive_icon")) * factor))

func is_menu_control(control: Node) -> bool:
	var ancestor := control
	while ancestor != null:
		if ancestor is SettingsPanel or ancestor is PauseLayer: return true
		if ancestor.scene_file_path == "res://scenes/MainMenu.tscn": return true
		ancestor = ancestor.get_parent()
	return false
