class_name DeathblowMarker
extends Control

signal activated

var actionable := true
var remaining := 1.0
var pulse := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	z_index = 20
	size = Vector2(80, 80)
	pivot_offset = size * 0.5

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= 38

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventScreenTouch and event.pressed:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if _has_point(point):
			get_viewport().set_input_as_handled()
			activated.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION: activated.emit()

func _draw() -> void:
	var center := size * 0.5
	for glow in range(5, 0, -1): draw_circle(center, 9 + glow * 4, Color(1, 0.02, 0.01, 0.035 * (6 - glow)))
	draw_circle(center, 12 + sin(pulse) * 0.8, Color("#dc0d0d"))
	if actionable: draw_arc(center, 26, 0, TAU, 64, Color(1, 0.65, 0.4, 0.65), 1.5, true)
	draw_arc(center, 19, -PI * 0.5, -PI * 0.5 + TAU * remaining, 64, Color("#ff3830"), 3, true)
	draw_circle(center, 5, Color("#fff0b2"))
	draw_circle(center, 2, Color.WHITE)

