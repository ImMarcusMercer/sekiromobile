class_name DuelJoystick
extends Control

var value := Vector2.ZERO
var pointer := -1
var mouse_held := false
const TRAVEL := 52.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= size.x * 0.5

func _draw() -> void:
	var factor := size.x / 160.0
	var center := size * 0.5
	draw_circle(center, 79 * factor, Color(0.04, 0.05, 0.06, 0.55))
	draw_arc(center, 79 * factor, 0, TAU, 80, Color(0.85, 0.78, 0.6, 0.7), 2.0, true)
	draw_arc(center, TRAVEL * factor, 0, TAU, 64, Color(0.85, 0.78, 0.6, 0.18), 1.0, true)
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + direction * 66 * factor, center + direction * 72 * factor, Color("#b5a17a"), 2, true)
	var thumb := center + value * TRAVEL * factor
	draw_circle(thumb, 28 * factor, Color(0.48, 0.45, 0.36, 0.9))
	draw_arc(thumb, 28 * factor, 0, TAU, 48, Color("#e6d2a3"), 2.0, true)
	draw_circle(thumb, 6 * factor, Color("#e6d2a3"))

func update_value(point: Vector2) -> void:
	value = ((point - size * 0.5) / (TRAVEL * size.x / 160.0)).limit_length(1.0)
	if value.length() < float(GamePreferences.current().data.joystick_deadzone): value = Vector2.ZERO
	queue_redraw()

func release() -> void:
	pointer = -1
	mouse_held = false
	value = Vector2.ZERO
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and pointer == -1 and _has_point(point):
			pointer = event.index
			update_value(point)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == pointer:
			release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == pointer and pointer != -1:
		update_value(get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and mouse_held:
		update_value(get_global_transform_with_canvas().affine_inverse() * event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and mouse_held:
		release()

func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_held = event.pressed
		if mouse_held: update_value(event.position)
		else: release()
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: release()
