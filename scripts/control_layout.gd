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

static func position_for(id: String, viewport_size: Vector2, custom: Dictionary) -> Vector2:
	var spec: Array = BUTTONS[id]
	var position: Vector2 = custom.get(id, spec[1] / Vector2(1280, 720))
	var dimensions := Vector2(spec[2], spec[2]) if id not in ["menu", "pause"] else Vector2(spec[2], 32)
	return (position * viewport_size).clamp(Vector2.ZERO, viewport_size - dimensions)

static func apply(root: Node) -> void:
	var viewport_size := root.get_viewport().get_visible_rect().size
	for control in root.find_children("*", "Control", true, false):
		var id := str(control.get_meta("layout_id", ""))
		if not BUTTONS.has(id): continue
		control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		control.position = position_for(id, viewport_size, GamePreferences.current().data.button_layout)
