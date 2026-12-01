class_name CombatButton
extends Control

signal pressed
signal button_down
signal button_up
signal cancelled

var text := ""
var pointer := -1
var held := false
var cooldown := 0.0
var charge := 0.0
var icon: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= size.x * 0.5

func _draw() -> void:
	var center := size * 0.5
	var radius := size.x * 0.5 - 2.0
	draw_circle(center, radius, Color(0.16, 0.18, 0.19, 0.94) if held else Color(0.06, 0.07, 0.08, 0.78))
	draw_arc(center, radius, 0, TAU, 64, Color("#f4d994") if held else Color("#b5a17a"), 2.0, true)
	draw_arc(center, radius - 5, 0, TAU, 64, Color(0.8, 0.75, 0.6, 0.18), 1.0, true)
	if cooldown > 0.0:
		draw_arc(center, radius - 2, -PI * 0.5, -PI * 0.5 + TAU * cooldown, 64, Color("#6fa5b3"), 4.0, true)
	if charge > 0.0:
		draw_arc(center, radius - 2, -PI * 0.5, -PI * 0.5 + TAU * charge, 64, Color("#f5d986"), 4.0, true)
	var font := ThemeDB.fallback_font
	var font_size := 13 if size.x < 80 else 15
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while width > size.x - 14 and font_size > 10:
		font_size -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if icon != null:
		var painted := UIIcons.is_painted(icon)
		var extent := size.x * (0.50 if painted else 0.34)
		draw_texture_rect(icon, Rect2(center.x - extent * 0.5, size.y * (0.10 if painted else 0.17), extent, extent), false)
	var baseline := size.y * 0.76 if icon != null else center.y + font_size * 0.35
	draw_string(font, Vector2(center.x - width * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#f4ead6"))

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventScreenTouch:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and pointer == -1 and _has_point(point):
			pointer = event.index
			set_held(true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == pointer:
			pointer = -1
			set_held(false)
			if _has_point(point): pressed.emit()
			get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		set_held(event.pressed)
		if not event.pressed and _has_point(event.position): pressed.emit()
		accept_event()

func set_held(value: bool) -> void:
	if held == value: return
	held = value
	if held: button_down.emit()
	else: button_up.emit()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pointer = -1
		if held:
			held = false
			cancelled.emit()
			queue_redraw()
