extends CanvasLayer

var actor: Fighter
var label: Label
var refresh_left := 0.0
var manually_visible := false

func _ready() -> void:
	layer = 28
	label = Label.new()
	label.position = Vector2(22,155)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",Color("#ffe1a6"))
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x",2)
	label.add_theme_constant_override("shadow_offset_y",2)
	add_child(label)
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		manually_visible = not visible
		GamePreferences.current().data.ai_debug = false
		visible = manually_visible
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	visible = GamePreferences.current().data.get("ai_debug",false) or manually_visible
	if not visible or not is_instance_valid(actor): return
	refresh_left -= delta
	if refresh_left > 0: return
	refresh_left = .1
	var ai := actor.enemy_ai
	if ai == null:
		label.text = "AI: waiting / scripted training"
		return
	var weapon := actor.weapon_controller
	var mode := weapon.mode if weapon != null else "sword"
	if actor.has_node("OathEquipment"): mode = actor.get_node("OathEquipment").mode
	var distance := actor.global_position.distance_to(actor.opponent.global_position) if is_instance_valid(actor.opponent) else 0.0
	var phase := "startup" if actor.attack_left > 0 and not actor.attack_done else ("recovery" if actor.attack_left > 0 else "idle")
	var hitbox := "off" if actor.attack_done or actor.attack_left <= 0 else ("arrow launch" if mode == "bow" else "weapon contact at impact")
	if weapon != null and not weapon.arrows.is_empty(): hitbox = "%d swept arrow(s)" % weapon.arrows.size()
	if weapon != null and weapon.switch_left > 0: phase = "weapon switch (locked)"
	var selected := weapon.active_id if weapon != null and not weapon.active_id.is_empty() else actor.move_sequence.active_id
	label.text = "AI %s | distance %.2fm\nOpening: %s (%d)\nAttack: %s / %s\nAggression %.2f | Defense %.2f\nWeapon: %s | Hitbox: %s\nPhase: %s | F8 toggle" % [EnemyAIController.State.keys()[ai.state],distance,ai.opening.reason,ai.opening.severity,actor.attack_kind,selected,ai.aggression_score,ai.defensive_priority,mode,hitbox,phase]
