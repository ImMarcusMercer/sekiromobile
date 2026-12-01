class_name ProfileStatus
extends Control

var rank_context := false
var last_state := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300, 100)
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
	var center := Vector2(44, 48)
	draw_arc(center, 29, 0, TAU, 64, Color(0.55, 0.53, 0.45, 0.25), 4, true)
	var fill := 0.0 if rank_context else float(progress.data.xp % 100) / 100.0
	if fill > 0: draw_arc(center, 29, -PI / 2, -PI / 2 + TAU * fill, 64, Color("#e4cf9e"), 4, true)
	var font := ThemeDB.fallback_font
	var level := "-" if rank_context else str(progress.player_level())
	draw_string(font, center + Vector2(-16 if rank_context else -9, -7), "RANK" if rank_context else "LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d0c5ad"))
	draw_string(font, center + Vector2(-font.get_string_size(level, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x / 2, 17), level, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#f4ead6"))
	draw_string(font, Vector2(86, 27), "Credits  %d" % progress.data.credits, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#ead5a8"))
	draw_string(font, Vector2(86, 53), "Skill points  %d" % progress.data.skill_points, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f0ede4"))
	var caption := "Rank: Unranked" if rank_context else "XP %d / %d" % [progress.data.xp, progress.player_level() * 100]
	draw_string(font, Vector2(86, 79), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#c5d0d2"))
