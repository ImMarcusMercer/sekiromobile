class_name CombatNotices
extends Control

var camera: Camera3D
var entries: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30

func show_notice(actor: Fighter, message: String, adverse: bool) -> void:
	var existing := entries.filter(func(entry): return entry.actor == actor)
	if existing.size() >= 3:
		existing[0].label.queue_free()
		entries.erase(existing[0])
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(250, 36)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 21 if message.begins_with("-") else 16)
	label.add_theme_color_override("font_color", Color("#ff514b") if adverse else Color("#fff1c5"))
	label.add_theme_color_override("font_outline_color", Color("#130b09"))
	label.add_theme_constant_override("outline_size", 5)
	add_child(label)
	for entry in entries:
		if entry.actor == actor: entry.stack += 1
	entries.append({"actor": actor, "label": label, "adverse": adverse, "age": 0.0, "stack": 0})
	if entries.size() > 10:
		entries[0].label.queue_free()
		entries.pop_front()

func _process(delta: float) -> void:
	for index in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[index]
		entry.age += delta
		if not is_instance_valid(entry.actor) or entry.age > 1.25:
			entry.label.queue_free()
			entries.remove_at(index)
			continue
		var point: Vector3 = entry.actor.global_position + Vector3.UP * (0.65 if entry.adverse else 2.9)
		entry.label.visible = not camera.is_position_behind(point)
		if not entry.label.visible: continue
		var screen := camera.unproject_position(point)
		entry.label.position = screen + Vector2(-125, (18 if entry.adverse else -35) - entry.age * 18 - entry.stack * 24)
		entry.label.modulate.a = minf(1, (1.25 - entry.age) * 4)
