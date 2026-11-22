class_name LayoutDragHandle
extends CombatButton

signal selected

var drag_pointer := -1
var dragging := false
var grab_offset := Vector2.ZERO

func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		dragging = false
		drag_pointer = -1

func _draw() -> void:
	if name == "joystick":
		var center := size * 0.5
		draw_circle(center, size.x * 0.48, Color("#19292f"))
		draw_arc(center, size.x * 0.48, 0, TAU, 64, Color("#cbb78a"), 2, true)
		draw_circle(center, 28, Color("#786d51"))
		draw_arc(center, 28, 0, TAU, 48, Color("#e4cf9e"), 2, true)
		draw_circle(center, 5, Color("#e4cf9e"))
		return
	if is_equal_approx(size.x, size.y):
		super._draw()
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#33464c") if held else Color("#19292f")
	style.border_color = Color("#cbb78a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	draw_string(ThemeDB.fallback_font, Vector2(8, size.y * 0.65), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#eee0c4"))

func _has_point(point: Vector2) -> bool:
	return super._has_point(point) if is_equal_approx(size.x, size.y) else Rect2(Vector2.ZERO, size).has_point(point)

func place(point: Vector2) -> void:
	var bounds := ControlLayout.safe_rect(get_viewport())
	var minimum := bounds.position.max(Vector2(0, 150))
	position = (point - grab_offset).clamp(minimum, (bounds.end - size).max(minimum))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and drag_pointer == -1 and get_global_rect().has_point(event.position):
			drag_pointer = event.index
			selected.emit()
			grab_offset = event.position - global_position
			set_held(true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == drag_pointer:
			drag_pointer = -1
			set_held(false)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == drag_pointer:
		place(event.position)
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging: selected.emit()
		grab_offset = get_global_mouse_position() - global_position
		set_held(dragging)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		place(get_global_mouse_position())
		accept_event()
