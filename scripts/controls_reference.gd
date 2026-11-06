class_name ControlsReference
extends VBoxContainer

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var prefs := GamePreferences.current()
	var rows := [
		["arena", "Move", "%s / %s / %s / %s, arrows, left stick or joystick." % [OS.get_keycode_string(prefs.key("move_forward")), OS.get_keycode_string(prefs.key("move_left")), OS.get_keycode_string(prefs.key("move_back")), OS.get_keycode_string(prefs.key("move_right"))]],
		["sword", "Attack", "Left mouse / %s / X. Tap to slash; hold to thrust." % OS.get_keycode_string(prefs.key("attack"))],
		["shield", "Deflect / Block", "Right mouse / %s / LB. Tap at impact to deflect; hold to block." % OS.get_keycode_string(prefs.key("guard"))],
		["jump", "Jump", "%s / A. Jump at the white glint; press again nearby to stop a sweep with a jump counter." % OS.get_keycode_string(prefs.key("jump"))],
		["dash", "Dash / Mikiri", "%s / B. Use a direction to dodge; neutral dash counters thrusts." % OS.get_keycode_string(prefs.key("dash"))],
		["lock_on", "Lock-on / Camera", "%s / RB toggles lock-on. Unlocked: middle-mouse drag, right-side touch drag or right stick." % OS.get_keycode_string(prefs.key("lock_on"))],
		["whirlwind", "Combat Arts", "%s / %s / %s or D-pad left / up / right. Spend Focus on equipped Arts." % [OS.get_keycode_string(prefs.key("art_1")), OS.get_keycode_string(prefs.key("art_2")), OS.get_keycode_string(prefs.key("art_3"))]],
		["flask", "Items", "%s / %s or D-pad down / right-stick press. Use equipped consumables." % [OS.get_keycode_string(prefs.key("item_1")), OS.get_keycode_string(prefs.key("item_2"))]],
		["sword", "Deathblow", "Attack, %s or tap the red marker near a staggered opponent." % OS.get_keycode_string(prefs.key("deathblow"))],
		["descent", "Heavy attack", "%s / Y. A slower strike with more posture damage." % OS.get_keycode_string(prefs.key("heavy"))],
	]
	for data in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		add_child(row)
		var icon := TextureRect.new()
		icon.texture = UIIcons.get_icon(data[0])
		icon.custom_minimum_size = Vector2(26, 26)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var label := Label.new()
		label.text = data[1] + "\n" + data[2]
		label.custom_minimum_size.x = 360
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 14)
		row.add_child(label)
