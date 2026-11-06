extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var center := Vector2(size.x * 0.77, size.y * 0.39)
	var radius := size.y * 0.27
	for stroke in range(3):
		draw_arc(center + Vector2(stroke * 2, -stroke), radius + stroke * 3, -2.9, 1.8, 100, Color(0.77, 0.65, 0.43, 0.07 - stroke * 0.014), 1.5, true)
	var gold := Color(0.78, 0.67, 0.45, 0.3)
	draw_line(Vector2(size.x * 0.57, size.y * 0.88), Vector2(size.x * 0.93, size.y * 0.88), gold, 1, true)
	draw_line(Vector2(size.x * 0.93, size.y * 0.15), Vector2(size.x * 0.93, size.y * 0.26), gold, 1, true)
