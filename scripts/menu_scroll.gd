class_name MenuScroll
extends ScrollContainer

# ScreenTouch is handled directly, including when mouse emulation is disabled.
# Native ScrollContainer retains wheel, trackpad, scrollbar and focus navigation.
var touch_index := -1
var start_position := Vector2.ZERO
var initial_scroll := 0
var dragging := false

func _ready() -> void:
	follow_focus = true
	scroll_deadzone = 12
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		touch_index = -1
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and get_global_rect().has_point(event.position) and not nested_scroll_at(event.position):
			touch_index = event.index
			start_position = event.position
			initial_scroll = scroll_vertical
			dragging = false
		elif event.index == touch_index and not event.pressed:
			if dragging:
				propagate_notification(Control.NOTIFICATION_SCROLL_END)
				get_viewport().set_input_as_handled()
			touch_index = -1
			dragging = false
	elif event is InputEventScreenDrag and event.index == touch_index:
		if not dragging and absf(event.position.y - start_position.y) > scroll_deadzone:
			dragging = true
			propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		if dragging:
			scroll_vertical = initial_scroll + roundi(start_position.y - event.position.y)
			get_viewport().set_input_as_handled()

func nested_scroll_at(point: Vector2) -> bool:
	for control in find_children("*","ScrollContainer",true,false):
		if control is MenuScroll and control.is_visible_in_tree() and control.get_global_rect().has_point(point): return true
	return false
