class_name NetworkPracticeView
extends Node3D

var world: NetworkPracticeWorld
var driver := NetworkInputStream.new()
var camera: Camera3D
var joystick: DuelJoystick
var status: Label
var health: ProgressBar
var posture: ProgressBar
var foe_health: ProgressBar
var foe_posture: ProgressBar
var local_id := 0
var focused := true
var input_enabled := true
var releasing_controls := false
var mouse_attack := false
var mouse_guard := false
var previous_camera: Camera3D
var menu_scene: Node
var menu_process_mode := Node.PROCESS_MODE_INHERIT
var hidden_layers: Array[CanvasLayer] = []
var deathblow_marker: DeathblowMarker
var peril_symbol: Label
var focus_bar: ProgressBar
var equipment_status: Label
var art_buttons: Array[CombatButton] = []
var item_buttons: Array[CombatButton] = []
var recovery_dash_button: CombatButton
var combat_notice: Label
var hud: Control
var practice_menu: PanelContainer
var player_caption: Label
var opponent_caption: Label
var player_posture_caption: Label
var opponent_posture_caption: Label
var attack_control: CombatButton
var deathblow_control: CombatButton
var held_sources := {"attack":{},"guard":{}}
var battle_results: BattleResults
var help_label: Label

func _ready() -> void:
	world = get_parent()
	local_id = multiplayer.get_unique_id()
	previous_camera = get_viewport().get_camera_3d()
	menu_scene = get_tree().current_scene
	if menu_scene != null and menu_scene != world:
		menu_process_mode = menu_scene.process_mode
		menu_scene.process_mode = Node.PROCESS_MODE_DISABLED
		if menu_scene is Node3D: menu_scene.hide()
		for layer in menu_scene.find_children("*", "CanvasLayer", true, false):
			if layer.visible:
				hidden_layers.append(layer)
				layer.hide()
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -30, 0)
	light.light_energy = 1.3
	add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("293541")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("bac8d1")
	environment.environment.ambient_light_energy = 0.6
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("6a7272")
	floor_mesh.material_override = material
	add_child(floor_mesh)
	camera = Camera3D.new()
	camera.environment = environment.environment
	environment.free()
	camera.fov = 60
	add_child(camera)
	camera.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = root
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen_blood := preload("res://scripts/screen_blood.gd").new()
	root.add_child(screen_blood)
	screen_blood.bind(world.fighters[local_id])
	peril_symbol = Label.new()
	peril_symbol.name = "OpponentPeril"
	peril_symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peril_symbol.add_theme_font_override("font", preload("res://assets/fonts/PerilGlyph.ttf"))
	peril_symbol.add_theme_font_size_override("font_size", 64)
	peril_symbol.add_theme_color_override("font_color", Color("ff2424"))
	peril_symbol.add_theme_color_override("font_outline_color", Color("380808"))
	peril_symbol.add_theme_constant_override("outline_size", 6)
	root.add_child(peril_symbol)
	peril_symbol.hide()
	combat_notice = Label.new()
	combat_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_notice.add_theme_font_size_override("font_size", 22)
	combat_notice.add_theme_constant_override("outline_size", 5)
	root.add_child(combat_notice)
	deathblow_marker = DeathblowMarker.new()
	root.add_child(deathblow_marker)
	deathblow_marker.hide()
	deathblow_marker.activated.connect(func():
		if deathblow_marker.actionable and world.network.state == "running": driver.action("deathblow"))
	status = Label.new()
	status.position = Vector2(24, 20)
	root.add_child(status)
	health = bar(root, Vector2(24, 90), CombatRules.MAX_HP, Color("a93434"))
	posture = bar(root, Vector2(24, 112), CombatRules.MAX_POSTURE, Color("d5aa55"))
	foe_health = bar(root, Vector2(24, 148), CombatRules.MAX_HP, Color("a93434"))
	foe_posture = bar(root, Vector2(24, 170), CombatRules.MAX_POSTURE, Color("d5aa55"))
	focus_bar = bar(root, Vector2(24, 206), 100, Color("74baca"))
	equipment_status = Label.new()
	equipment_status.position = Vector2(24, 236)
	root.add_child(equipment_status)
	var local_actor: Fighter = world.fighters[local_id]
	for slot in range(3):
		var art_button := equipment_button(root, "ART %d" % (slot + 1), Vector2(24 + slot * 86, -286))
		art_button.set_meta("layout_id", "art_%d" % (slot + 1))
		art_button.icon = UIIcons.get_icon(local_actor.combatant_state.art_slots[slot])
		art_button.button_down.connect(func(): driver.action("art",slot))
		art_button.button_up.connect(func():
			if not releasing_controls: driver.action("art_release",slot))
		art_button.cancelled.connect(func(): driver.action("art_cancel"))
		art_buttons.append(art_button)
	for slot in range(2):
		var id: String = local_actor.combatant_state.item_slots[slot]
		var item_button := equipment_button(root, str(SkillCatalog.ITEMS.get(id, {}).get("short", "EMPTY")), Vector2(24 + slot * 86, -380))
		item_button.set_meta("layout_id", "item_%d" % (slot + 1))
		item_button.icon = UIIcons.get_icon(id)
		item_button.pressed.connect(func(): driver.action("item", id))
		item_buttons.append(item_button)
	joystick = DuelJoystick.new()
	joystick.set_meta("layout_id", "joystick")
	root.add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 24
	joystick.offset_top = -190
	joystick.offset_right = 184
	joystick.offset_bottom = -30
	var attack_button := button(root, "ATTACK", Vector2(-124, -140))
	attack_control = attack_button
	attack_button.button_down.connect(func(): set_held_source("attack", "touch", true))
	attack_button.button_up.connect(func(): set_held_source("attack", "touch", false))
	attack_button.cancelled.connect(func(): set_held_source("attack", "touch", false))
	var guard_button := button(root, "DEFLECT", Vector2(-234, -140))
	guard_button.button_down.connect(func(): set_held_source("guard", "touch", true))
	guard_button.button_up.connect(func(): set_held_source("guard", "touch", false))
	guard_button.cancelled.connect(func(): set_held_source("guard", "touch", false))
	button(root, "JUMP", Vector2(-124, -250)).pressed.connect(func(): driver.action("jump"))
	recovery_dash_button = button(root, "DASH", Vector2(-234, -250))
	recovery_dash_button.pressed.connect(func(): driver.action("dash", driver.movement))
	deathblow_control = button(root, "DEATHBLOW", Vector2(-344, -140))
	deathblow_control.pressed.connect(func(): driver.action("deathblow"))
	var leave := Button.new()
	leave.text = "Menu"
	leave.set_meta("layout_id", "menu")
	root.add_child(leave)
	leave.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	leave.offset_left = -184
	leave.offset_top = 24
	leave.offset_right = -24
	leave.offset_bottom = 72
	leave.pressed.connect(toggle_menu)
	player_caption = hud_label("You", health)
	opponent_caption = hud_label("Opponent", foe_health)
	player_posture_caption = hud_label("Your posture", posture)
	opponent_posture_caption = hud_label("Opponent posture", foe_posture)
	build_practice_menu(root)
	battle_results = preload("res://scenes/ui/results/BattleResults.tscn").instantiate()
	root.add_child(battle_results)
	battle_results.action_requested.connect(result_navigation)
	get_viewport().size_changed.connect(layout_hud)
	GamePreferences.current().changed.connect(refresh_preferences)
	layout_hud()

func bar(parent: Control, at: Vector2, maximum: float, color: Color) -> ProgressBar:
	var result := ProgressBar.new()
	result.position = at
	result.size = Vector2(240, 16)
	result.max_value = maximum
	result.show_percentage = false
	var style := StyleBoxFlat.new()
	style.bg_color = color
	result.add_theme_stylebox_override("fill", style)
	var background := StyleBoxFlat.new()
	background.bg_color = Color("263039")
	result.add_theme_stylebox_override("background", background)
	parent.add_child(result)
	return result

func button(parent: Control, caption: String, at: Vector2) -> CombatButton:
	var result := CombatButton.new()
	result.name = caption
	var id: String = {"ATTACK": "attack", "DEFLECT": "deflect", "JUMP": "jump", "DASH": "dash"}.get(caption, "")
	if not id.is_empty(): result.set_meta("layout_id", id)
	result.icon = UIIcons.get_icon({"ATTACK": "sword", "DEFLECT": "shield", "DEATHBLOW": "sword"}.get(caption, id))
	result.text = caption
	parent.add_child(result)
	result.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	result.offset_left = at.x
	result.offset_top = at.y
	result.offset_right = at.x + 96
	result.offset_bottom = at.y + 96
	return result

func equipment_button(parent: Control, caption: String, at: Vector2) -> CombatButton:
	var control := CombatButton.new()
	control.text = caption
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	control.offset_left = at.x
	control.offset_top = at.y
	control.offset_right = at.x + 78
	control.offset_bottom = at.y + 78
	return control

static func warning_for(foe: Fighter) -> String:
	if foe.hearts <= 0 or foe.combat_locked or foe.attack_done or foe.attack_left <= 0 or foe.attack_impact_left <= 0: return ""
	return CombatRules.warning_type(foe.attack_kind)

func _physics_process(delta: float) -> void:
	if not world.result.is_empty():
		if not battle_results.visible: show_battle_result()
		return
	if not world.fighters.has(local_id): return
	var actor: Fighter = world.fighters[local_id]
	var sign_ := 1.0 if world.config.participants[local_id].slot == 0 else -1.0
	var keyboard := Vector2.ZERO
	if focused and not practice_menu.visible:
		var prefs := GamePreferences.current()
		keyboard = Vector2(float(Input.is_physical_key_pressed(prefs.key("move_right"))) - float(Input.is_physical_key_pressed(prefs.key("move_left"))),
			float(Input.is_physical_key_pressed(prefs.key("move_back"))) - float(Input.is_physical_key_pressed(prefs.key("move_forward"))))
	var axis := (keyboard + joystick.value).limit_length(1) if focused and not practice_menu.visible else Vector2.ZERO
	var right := Vector3(camera.global_basis.x.x, 0, camera.global_basis.x.z).normalized()
	var back := Vector3(camera.global_basis.z.x, 0, camera.global_basis.z.z).normalized()
	var travel := right * axis.x + back * axis.y
	driver.movement = Vector2(travel.x, travel.z).limit_length(1)
	if input_enabled and world.network.state == "running":
		var ack: int = world.authority.participants[local_id].event_ack if world.authority != null else world.event_acknowledgments.get(local_id, 0)
		var packet := driver.next_packet(world.config.id, world.config.epoch, ack)
		if packet.is_empty():
			world.network.leave("Input connection stalled. Rejoin the room to continue.")
			return
		world.network.submit_match_input(packet)
	var displayed := world.displayed_position(local_id)
	var foe_actor: Fighter = actor.opponent
	var toward := (foe_actor.global_position - actor.global_position).normalized()
	toward.y = 0
	if toward.length_squared() < 0.01: toward = Vector3(0, 0, -sign_)
	var desired := displayed - toward.normalized() * 5.0 + Vector3.UP * 3.1
	camera.position = camera.position.lerp(desired, 1.0 - exp(-9.0 * delta))
	camera.look_at(world.global_position + displayed + toward * 1.5 + Vector3.UP * 1.35)
	health.value = actor.hp
	posture.value = actor.posture
	health.max_value = actor.health_cap()
	focus_bar.value = actor.focus
	equipment_status.text = "Focus"
	recovery_dash_button.text = "ROLL" if actor.prone_waiting or actor.roll_recovery_left > 0 else "DASH"
	recovery_dash_button.queue_redraw()
	if actor.buff_left > 0: equipment_status.text += "  %s %.1fs" % [str(SkillCatalog.ITEMS.get(actor.buff_id, {}).get("short", actor.buff_id)), actor.buff_left]
	for slot in range(art_buttons.size()):
		var id: String = actor.combatant_state.art_slots[slot]
		var art: Dictionary = SkillCatalog.ARTS.get(id, {})
		art_buttons[slot].text = "RELEASE" if id == "one_mind" and actor.art_preparing else SkillCatalog.short_art_name(id)
		art_buttons[slot].tooltip_text = str(art.get("name", "Empty slot"))
		art_buttons[slot].cooldown = float(actor.art_cooldowns.get(id, 0)) / maxf(1, float(art.get("cooldown", 1)))
		art_buttons[slot].modulate.a = (1.0 if not art.is_empty() and actor.focus >= float(art.get("focus", 0)) else 0.45) * float(GamePreferences.current().data.touch_opacity)
		art_buttons[slot].queue_redraw()
	for slot in range(item_buttons.size()):
		var id: String = actor.combatant_state.item_slots[slot]
		item_buttons[slot].text = "%s %d" % [str(SkillCatalog.ITEMS.get(id, {}).get("short", "EMPTY")), actor.combatant_state.available_item(id)]
		item_buttons[slot].cooldown = actor.item_cooldown / SkillCatalog.ITEM_COOLDOWN
		item_buttons[slot].queue_redraw()
	deathblow_marker.hide()
	peril_symbol.hide()
	combat_notice.hide()
	if not world.feedback.is_empty() and Time.get_ticks_msec() < world.feedback.expires:
		var received: bool = world.feedback.victim == local_id or (world.feedback.attacker == local_id and world.feedback.outcome in ["DEFLECT", "MIKIRI"])
		var subject: Fighter = actor if received else world.fighters[world.feedback.victim]
		var notice_point := subject.global_position + Vector3.UP * (0.55 if received else 2.3)
		if not camera.is_position_behind(notice_point):
			combat_notice.text = {"HIT": "Hit received" if received else "Hit", "BLOCK": "Blocked", "DEFLECT": "Attack deflected" if received else "Deflected", "MIKIRI": "Mikiri counter", "DODGE": "Dodged", "INVULNERABLE": "Evaded"}.get(world.feedback.outcome, "")
			combat_notice.position = camera.unproject_position(notice_point) - Vector2(50, 0)
			combat_notice.modulate = Color("ff4444") if received else Color("fff0cc")
			combat_notice.show()
	for id in world.fighters:
		if id == local_id: continue
		foe_health.value = world.fighters[id].hp
		foe_posture.value = world.fighters[id].posture
		var foe: Fighter = world.fighters[id]
		foe_health.max_value = foe.health_cap()
		var warning := warning_for(foe)
		var warning_point := foe.global_position + Vector3.UP * 2.6
		if world.network.state == "running" and not warning.is_empty() and not camera.is_position_behind(warning_point):
			peril_symbol.text = CombatRules.warning_glyph(warning)
			peril_symbol.position = camera.unproject_position(warning_point) - Vector2(32, 40)
			peril_symbol.show()
		var point := foe.global_position + Vector3.UP * 1.25
		if world.network.state == "running" and foe.hearts > 0 and foe.stagger_left > 0 and foe.posture >= foe.max_posture and not foe.combat_locked and not camera.is_position_behind(point):
			deathblow_marker.show()
			deathblow_marker.position = camera.unproject_position(point) - deathblow_marker.size * 0.5
			deathblow_marker.remaining = clampf(foe.stagger_left / CombatRules.DEATHBLOW_WINDOW, 0, 1)
			deathblow_marker.actionable = not actor.combat_locked and actor.hearts > 0 and actor.position.distance_to(foe.position) <= 3.0
			deathblow_marker.pulse = 0 if GamePreferences.current().data.reduced_motion else Time.get_ticks_msec() * 0.014
			deathblow_marker.queue_redraw()
	status.text = {"running": "Practice duel", "loading": "Preparing duel", "countdown": "Get ready", "finished": world.network.status}.get(world.network.state, "Practice duel")
	player_caption.text = "You  " + hearts_text(actor.hearts)
	opponent_caption.text = "Opponent  " + hearts_text(actor.opponent.hearts)
	player_posture_caption.text = "Staggered" if actor.stagger_left > 0 else "Your posture"
	opponent_posture_caption.text = "Deathblow opportunity" if deathblow_marker.visible else "Opponent posture"
	posture.max_value = actor.max_posture
	foe_posture.max_value = actor.opponent.max_posture
	for meter in [posture, foe_posture]:
		meter.modulate = Color("ff7353") if meter.value > meter.max_value * 0.75 else Color.WHITE
	attack_control.charge = clampf(actor.hold_time / CombatRules.HOLD_THRUST_TIME, 0, 1) if actor.light_pending else 0.0
	attack_control.queue_redraw()
	deathblow_control.visible = deathblow_marker.visible and not practice_menu.visible


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(battle_results) and battle_results.visible: return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		toggle_menu()
		get_viewport().set_input_as_handled()
		return
	if not focused or practice_menu.visible or world.network.state != "running": return
	if event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_attack = event.pressed
			set_held_source("attack", "mouse", event.pressed)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			mouse_guard = event.pressed
			set_held_source("guard", "mouse", event.pressed)
	if event is InputEventKey and event.pressed and not event.echo:
		var prefs := GamePreferences.current()
		for action in ["attack","guard","jump","heavy","deathblow","dash","art_1","art_2","art_3","item_1","item_2"]:
			if event.keycode != prefs.key(action): continue
			match action:
				"attack", "guard": set_held_source(action,"key:%d" % event.keycode,true)
				"jump", "heavy", "deathblow": driver.action(action)
				"dash": driver.action("dash",driver.movement)
				"art_1", "art_2", "art_3": driver.action("art",int(action.right(1))-1)
				"item_1", "item_2": driver.action("item",world.fighters[local_id].combatant_state.item_slots[int(action.right(1))-1])

func _input(event: InputEvent) -> void:
	# Releases over UI must still release a mouse press begun in the viewport.
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and mouse_attack:
			mouse_attack = false
			set_held_source("attack", "mouse", false)
		if event.button_index == MOUSE_BUTTON_RIGHT and mouse_guard:
			mouse_guard = false
			set_held_source("guard", "mouse", false)
	if event is InputEventKey and not event.pressed:
		for slot in range(3):
			if event.keycode == GamePreferences.current().key("art_%d"%(slot+1)): driver.action("art_release",slot)
		for action in ["attack","guard"]: set_held_source(action,"key:%d" % event.keycode,false)

func set_held_source(action: String, source: String, down: bool) -> void:
	var was_held: bool = not held_sources[action].is_empty()
	if down: held_sources[action][source] = true
	else: held_sources[action].erase(source)
	var now_held: bool = not held_sources[action].is_empty()
	if was_held != now_held: driver.held(action,now_held)

func release_controls() -> void:
	releasing_controls = true
	# Keep touch visuals/ownership in sync with the released input stream when
	# a menu opens or focus is lost. A later press must emit a fresh down edge.
	if is_instance_valid(hud):
		for button in hud.find_children("*","Control",true,false):
			if button is CombatButton:
				button.pointer = -1
				button.set_held(false)
	for sources in held_sources.values(): sources.clear()
	mouse_attack = false
	mouse_guard = false
	driver.release_all()
	releasing_controls = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		release_controls()
		if joystick != null: joystick.release()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: focused = true

func _exit_tree() -> void:
	if is_instance_valid(menu_scene):
		menu_scene.process_mode = menu_process_mode
		if menu_scene is Node3D: menu_scene.show()
	for layer in hidden_layers:
		if is_instance_valid(layer): layer.show()
	if is_instance_valid(previous_camera): previous_camera.make_current()

func hearts_text(count: int) -> String:
	return "\u25cf ".repeat(maxi(0, count))

func hud_label(caption: String, meter: Control) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = Vector2(0, -24)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("f4ead6"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(label)
	return label

func layout_hud() -> void:
	ControlLayout.apply(hud)
	var bounds := ControlLayout.safe_rect(get_viewport())
	var center := bounds.get_center().x
	health.position = Vector2(bounds.end.x - 240, bounds.position.y + 46)
	foe_health.position = Vector2(bounds.position.x + 24, bounds.position.y + 46)
	focus_bar.position = health.position + Vector2(0, 34)
	for meter in [health, foe_health, focus_bar]: meter.size = Vector2(216, 12)
	equipment_status.position = focus_bar.position + Vector2(0, 14)
	posture.size = Vector2(minf(360, bounds.size.x * 0.3), 16)
	foe_posture.size = posture.size
	posture.position = Vector2(center - posture.size.x * 0.5, bounds.end.y - 48)
	foe_posture.position = Vector2(center - posture.size.x * 0.5, bounds.position.y + 52)
	status.position = Vector2(center - 65, bounds.position.y + 84)
	deathblow_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	deathblow_control.position = Vector2(center - 48, bounds.end.y - 180)
	practice_menu.size = Vector2(minf(520, bounds.size.x - 32), minf(380, bounds.size.y - 32))
	practice_menu.position = bounds.get_center() - practice_menu.size * 0.5

func build_practice_menu(root: Control) -> void:
	practice_menu = PanelContainer.new()
	practice_menu.z_index = 20
	root.add_child(practice_menu)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	practice_menu.add_child(column)
	var title := Label.new()
	title.text = "Practice duel
The match continues while this menu is open."
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var help := Label.new()
	help_label = help
	help.text = ""
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size", 16)
	column.add_child(help)
	for caption in ["Resume", "Leave practice"]:
		var control := Button.new()
		control.text = caption
		control.custom_minimum_size.y = 48
		column.add_child(control)
		if caption == "Resume": control.pressed.connect(toggle_menu)
		else: control.pressed.connect(func(): world.network.leave())
	practice_menu.hide()
	refresh_preferences()

func refresh_preferences() -> void:
	if not is_instance_valid(help_label): return
	help_label.text = "Drag the joystick to move. Tap Jump or Dash to evade.\nTap Attack to slash; hold to thrust.\nTap Defend to deflect; hold to block. Tap Heavy for a heavy strike.\nTap equipped Art and item buttons to use them.\nTap the red marker for a deathblow. Supplies reset each match.\nThe match continues while this menu is open."
	layout_hud()

func toggle_menu() -> void:
	release_controls()
	joystick.release()
	mouse_attack = false
	mouse_guard = false
	practice_menu.visible = not practice_menu.visible
	for control in hud.get_children():
		if control is CombatButton or control is DuelJoystick:
			control.visible = not practice_menu.visible
			if control is CombatButton:
				control.pointer = -1
				control.set_held(false)

func show_battle_result() -> void:
	release_controls(); joystick.release(); input_enabled = false
	for child in hud.get_children():
		if child != battle_results and child is CanvasItem: child.hide()
	var own := multiplayer.get_unique_id()
	var winner := int(world.result.winner)
	var actor: Fighter = world.fighters[local_id]
	var data := {"won":winner == own,"title":"DRAW" if winner == 0 else ("VICTORY" if winner == own else "DEFEATED"),"identity":"Opponent - Private Practice PvP",
		"stats":[{"label":"Battle duration","value":BattleResults.duration(float(world.result.tick)/Engine.physics_ticks_per_second)}],
		"details":["Server-confirmed outcome","Hearts remaining: %d" % actor.hearts,"Detailed combat statistics are not included in the network result protocol."],
		"notice":"Practice match - No ranking, rewards or persistent inventory changes.","retry_label":"Return to Lobby"}
	battle_results.present(data)

func result_navigation(id: String) -> void:
	var destination := menu_scene
	world.network.leave("Match complete. Create or join a room for a rematch.")
	if id == "menu" and is_instance_valid(destination) and destination.has_method("show_main"):
		destination.show_main.call_deferred()
