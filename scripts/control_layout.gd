class_name ControlLayout
extends RefCounted

const BUTTONS := {
	"attack": ["ATTACK", Vector2(976, 568), 94, "sword"],
	"deflect": ["DEFLECT", Vector2(1178, 568), 94, "shield"],
	"dash": ["DASH", Vector2(1078, 618), 94, "dash"],
	"jump": ["JUMP", Vector2(978, 468), 78, "jump"],
	"lock_on": ["LOCK", Vector2(1178, 460), 78, "lock_on"],
	"item_1": ["ITEM 1", Vector2(985, 372), 74, "flask"],
	"item_2": ["ITEM 2", Vector2(895, 372), 74, "charm"],
	"art_1": ["ART 1", Vector2(265, 515), 82, "whirlwind"],
	"art_2": ["ART 2", Vector2(357, 515), 82, "gale"],
	"art_3": ["ART 3", Vector2(449, 515), 82, "descent"],
	"joystick": ["MOVE", Vector2(38, 512), 160, "arena"],
	"menu": ["MENU", Vector2(24, 73), 120, "back"],
	"pause": ["PAUSE", Vector2(154, 73), 80, "settings"],
}


static func dimensions_for(id: String, scales: Variant = null) -> Vector2:
	var spec: Array = BUTTONS[id]
	var effective: Dictionary = GamePreferences.current().data.get("button_scales", {}) if scales == null else scales
	var individual := float(effective.get(id, 1.0))
	if id in ["menu", "pause"]: return Vector2(float(spec[2])*individual, maxf(24,32*individual))
	return Vector2.ONE * float(spec[2]) * float(GamePreferences.current().data.touch_scale) * individual

static func safe_rect(viewport: Viewport) -> Rect2:
	var full := viewport.get_visible_rect()
	if not OS.has_feature("android"): return full
	var pixels := Rect2(DisplayServer.get_display_safe_area())
	var window_size := Vector2(DisplayServer.window_get_size())
	return logical_safe_rect(full.size, window_size, pixels, float(GamePreferences.current().data.safe_margin))

static func logical_safe_rect(canvas: Vector2, pixels: Vector2, safe_pixels: Rect2, margin: float) -> Rect2:
	var full := Rect2(Vector2.ZERO, canvas)
	if pixels.x <= 0 or pixels.y <= 0: return full
	var safe := full
	if safe_pixels.has_area():
		safe = full.intersection(Rect2(safe_pixels.position * canvas / pixels, safe_pixels.size * canvas / pixels))
	if not safe.has_area(): safe = full
	var padding := minf(margin, minf(safe.size.x, safe.size.y) * 0.1)
	return safe.grow(-padding)

static func position_for(id: String, viewport_size: Vector2, custom: Dictionary, bounds := Rect2()) -> Vector2:
	var spec: Array = BUTTONS[id]
	var position: Vector2 = custom.get(id, spec[1] / Vector2(1280, 720))
	if not bounds.has_area(): bounds = Rect2(Vector2.ZERO, viewport_size)
	return (position * viewport_size).clamp(bounds.position, (bounds.end - dimensions_for(id)).max(bounds.position))

static func apply(root: Node) -> void:
	var viewport_size := root.get_viewport().get_visible_rect().size
	var bounds := safe_rect(root.get_viewport())
	for control in root.find_children("*", "Control", true, false):
		var id := str(control.get_meta("layout_id", ""))
		if not BUTTONS.has(id): continue
		control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		if control is Button:
			control.custom_minimum_size = dimensions_for(id)
			control.clip_text = true
			var individual := float(GamePreferences.current().data.get("button_scales",{}).get(id,1.0))
			control.add_theme_font_size_override("font_size",maxi(10,roundi(16*individual)))
		control.size = dimensions_for(id)
		control.position = position_for(id, viewport_size, GamePreferences.current().data.button_layout, bounds)
		if id not in ["menu", "pause"]: control.modulate.a = float(GamePreferences.current().data.touch_opacity)
		control.queue_redraw()
	apply_hud(root)

static func apply_hud(root: Node) -> void:
	var bounds := safe_rect(root.get_viewport())
	for control in root.find_children("*", "Control", true, false):
		if not control.has_meta("safe_hud"): continue
		if not control.has_meta("safe_offsets"):
			control.set_meta("safe_offsets", Vector4(control.offset_left, control.offset_top, control.offset_right, control.offset_bottom))
		var original: Vector4 = control.get_meta("safe_offsets")
		control.offset_left = original.x
		control.offset_top = original.y
		control.offset_right = original.z
		control.offset_bottom = original.w
		var point: Vector2 = control.global_position
		control.global_position = point.clamp(bounds.position, (bounds.end - control.size).max(bounds.position))
