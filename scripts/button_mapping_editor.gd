class_name ButtonMappingEditor
extends CanvasLayer

var handles := {}
var message: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	var background := ColorRect.new()
	background.color = Color(0.035, 0.055, 0.06, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var hint := Label.new()
	hint.position = Vector2(24, 16)
	hint.text = "BUTTON MAPPING\nDrag controls with mouse or touch. Status bars stay fixed."
	hint.add_theme_font_size_override("font_size", 18)
	add_child(hint)
	message = Label.new()
	message.position = Vector2(24, 88)
	add_child(message)
	for data in [["Save", save_layout, -330], ["Reset", reset_layout, -220], ["Cancel", queue_free, -110]]:
		var button := Button.new()
		button.text = data[0]
		button.position = Vector2(get_viewport().get_visible_rect().size.x + data[2], 18)
		button.size = Vector2(100, 40)
		button.pressed.connect(data[1])
		add_child(button)
	var bars := Label.new()
	bars.text = "VITALITY  ━━━━━━━\nPOSTURE  ━━━━━━━"
	bars.position = Vector2(get_viewport().get_visible_rect().size.x - 260, 100)
	bars.modulate = Color("#a68a68")
	add_child(bars)
	for id in ControlLayout.BUTTONS:
		var spec: Array = ControlLayout.BUTTONS[id]
		var handle := LayoutDragHandle.new()
		handle.text = spec[0]
		handle.icon = UIIcons.get_icon(spec[3])
		handle.name = id
		handle.size = Vector2(spec[2], spec[2]) if id not in ["menu", "pause"] else Vector2(spec[2], 32)
		add_child(handle)
		handle.position = ControlLayout.position_for(id, get_viewport().get_visible_rect().size, GamePreferences.current().data.button_layout)
		handles[id] = handle

func save_layout() -> void:
	var positions := {}
	for id in handles: positions[id] = handles[id].position / get_viewport().get_visible_rect().size
	if GamePreferences.current().set_option("button_layout", positions) == OK: queue_free()
	else: message.text = "Layout could not be saved. Your previous layout is unchanged."

func reset_layout() -> void:
	for id in handles: handles[id].position = ControlLayout.position_for(id, get_viewport().get_visible_rect().size, {})

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
