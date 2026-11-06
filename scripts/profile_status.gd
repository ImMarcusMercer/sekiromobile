class_name ProfileStatus
extends Control

var rank_context := false
var last_state := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(258, 86)
	size = custom_minimum_size

func _process(_delta: float) -> void:
	var data := PlayerProgress.current().data
	var state := "%s/%s/%s/%s" % [data.xp, data.credits, data.skill_points, rank_context]
	if state != last_state:
		last_state = state
		queue_redraw()

func _draw() -> void:
	var progress := PlayerProgress.current()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.06, 0.88)
	style.border_color = Color(0.7, 0.6, 0.4, 0.35)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	var center := Vector2(42, 42)
	draw_arc(center, 29, 0, TAU, 64, Color(0.55, 0.53, 0.45, 0.25), 4, true)
	var fill := 0.0 if rank_context else float(progress.data.xp % 100) / 100.0
	if fill > 0: draw_arc(center, 29, -PI / 2, -PI / 2 + TAU * fill, 64, Color("#e4cf9e"), 4, true)
	var font := ThemeDB.fallback_font
	var level := "-" if rank_context else str(progress.player_level())
	draw_string(font, center + Vector2(-14 if rank_context else -8, -6), "RANK" if rank_context else "LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#b7ad95"))
	draw_string(font, center + Vector2(-font.get_string_size(level, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x / 2, 15), level, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f4ead6"))
	draw_string(font, Vector2(84, 24), "Credits  %d" % progress.data.credits, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#e4cf9e"))
	draw_string(font, Vector2(84, 46), "Skill points  %d" % progress.data.skill_points, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e8e3d7"))
	var caption := "Rank: Unranked" if rank_context else "XP %d / %d" % [progress.data.xp, progress.player_level() * 100]
	draw_string(font, Vector2(84, 68), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#a1b1b4"))
