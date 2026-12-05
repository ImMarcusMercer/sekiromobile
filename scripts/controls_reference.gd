class_name ControlsReference
extends VBoxContainer

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var rows := [
		["arena", "Move", "Drag the movement joystick."],
		["sword", "Attack", "Tap Attack to slash; hold to thrust."],
		["shield", "Deflect / Block", "Tap Defend at impact to deflect; hold to block."],
		["jump", "Jump", "Tap Jump to dodge a sweep. Tap again near the enemy to perform a jump counter."],
		["dash", "Dash / Mikiri", "Tap Dash with a joystick direction to dodge; neutral dash counters thrusts."],
		["lock_on", "Lock-on / Camera", "Tap Lock-on to toggle targeting. When unlocked, drag the right side of the screen to move the camera."],
		["whirlwind", "Combat Arts", "Tap an equipped Art button to use Focus. Hold and release chargeable Arts."],
		["flask", "Items", "Tap an equipped item button to use a consumable."],
		["sword", "Deathblow", "Tap Attack or the red marker near a staggered opponent."],
		["descent", "Heavy attack", "Tap Heavy for a slower strike with more posture damage."],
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
