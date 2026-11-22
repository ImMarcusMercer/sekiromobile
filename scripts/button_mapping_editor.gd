class_name ButtonMappingEditor
extends CanvasLayer

var handles := {}
var message: Label
var scales := {}
var selected_id := "attack"
var size_slider: HSlider
var size_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	var background := ColorRect.new()
	background.color = Color(0.035, 0.055, 0.06, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var hint := Label.new()
	hint.position = Vector2(24, 16)
	hint.text = "BUTTON MAPPING\nDrag to move. Select a control, then adjust its size."
	hint.add_theme_font_size_override("font_size", 18)
	add_child(hint)
	message = Label.new()
	message.position = Vector2(24, 122)
	add_child(message)
	scales = GamePreferences.current().data.get("button_scales", {}).duplicate()
	size_label = Label.new()
	size_label.position = Vector2(300, 78)
	add_child(size_label)
	size_slider = HSlider.new()
	size_slider.position = Vector2(540, 76)
	size_slider.custom_minimum_size = Vector2(250, 40)
	size_slider.min_value = 0.6
	size_slider.max_value = 1.8
	size_slider.step = 0.05
	add_child(size_slider)
	size_slider.value_changed.connect(resize_selected)
	for data in [["Save", save_layout, -330], ["Reset", reset_layout, -220], ["Cancel", queue_free, -110]]:
		var button := Button.new()
		button.text = data[0]
		button.set_meta("safe_hud", true)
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
		handle.size = ControlLayout.dimensions_for(id)
		add_child(handle)
		handle.position = ControlLayout.position_for(id, get_viewport().get_visible_rect().size, GamePreferences.current().data.button_layout, ControlLayout.safe_rect(get_viewport()))
		handles[id] = handle
		handle.selected.connect(func(): select_control(id))
	select_control("attack")
	for control in [hint, message, bars]: control.set_meta("safe_hud", true)
	ControlLayout.apply_hud(self)
	get_viewport().size_changed.connect(clamp_handles)

func save_layout() -> void:
	var positions := {}
	for id in handles: positions[id] = handles[id].position / get_viewport().get_visible_rect().size
	var next := GamePreferences.current().data.duplicate(true)
	next.button_layout = positions
	next.button_scales = scales.duplicate()
	if GamePreferences.current().commit(next) == OK: queue_free()
	else: message.text = "Layout could not be saved. Your previous layout is unchanged."

func reset_layout() -> void:
	scales.clear()
	for id in handles:
		handles[id].size = ControlLayout.dimensions_for(id, scales)
		handles[id].position = ControlLayout.position_for(id, get_viewport().get_visible_rect().size, {}, ControlLayout.safe_rect(get_viewport()))
	clamp_handles()
	select_control(selected_id)

func select_control(id: String) -> void:
	selected_id = id
	size_slider.set_value_no_signal(float(scales.get(id, 1.0)))
	size_label.text = "%s size: %d%%" % [ControlLayout.BUTTONS[id][0], roundi(size_slider.value * 100)]
	for key in handles:
		handles[key].modulate = Color("#ffe0a3") if key == id else Color.WHITE

func resize_selected(value: float) -> void:
	scales[selected_id] = value
	var handle: Control = handles[selected_id]
	var center := handle.position + handle.size * 0.5
	handle.size = ControlLayout.dimensions_for(selected_id, scales)
	handle.position = center - handle.size * 0.5
	handle.queue_redraw()
	clamp_handles()
	size_label.text = "%s size: %d%%" % [ControlLayout.BUTTONS[selected_id][0], roundi(value * 100)]

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()

func clamp_handles() -> void:
	var bounds := ControlLayout.safe_rect(get_viewport())
	for handle in handles.values():
		handle.position = handle.position.clamp(bounds.position, (bounds.end - handle.size).max(bounds.position))
	ControlLayout.apply_hud(self)
