extends Node3D

@export var encounter_id := ""

var practice_clock := 2.0
var dialogue: CombatDialogue
var player: Fighter
var enemy: Fighter
var combat_panels: Array[Dictionary] = []
var status_left := 0.0
var status: Label
var joystick: DuelJoystick
var camera: Camera3D
var lock_on := true
var lock_button: CombatButton
var camera_yaw := 0.0
var camera_pitch := 0.28
var camera_dragging := false
var look_pointer := -1
var hold_guard := false
var game_over := false
var arena_index := 0
var arena: ArenaBuilder
var arena_label: Label
var threat_label: Label
var peril_indicator: Control
var peril_symbol: Label
var peril_elapsed := 0.0
var dash_button: CombatButton
var light_button: CombatButton
var heal_button: CombatButton
var objective_label: Label
var results_panel: BattleResults
var results_title: Label
var results_detail: Label
var results_next: Button
var results_retry_save: Button
var campaign_result := {}
var encounter := {}
var deathblow_active := false
var deathblow_finished := false
var deathblow_tween: Tween
var deathblow_start := Vector3.ZERO
var deathblow_target := Vector3.ZERO
var deathblow_forward := Vector3.FORWARD
var deathblow_camera_start := Vector3.ZERO
var deathblow_impact_done := false
var posture_execution := false
var execution_outcome_applied := false
var execution_is_pvp := false
var execution_took_heart := false
const PVP_DEATHBLOW_DAMAGE_RATIO := 0.35 # Provisional local combat balance.
var mouse_attack := false
var mouse_guard := false
var attack_sources := {}
var guard_sources := {}
var art_buttons: Array[CombatButton] = []
var item_buttons: Array[CombatButton] = []
var buffs_label: Label
var pause_layer: PauseLayer
var encounter_mechanics: EncounterMechanics
var fight_seconds := 0.0
var damage_taken := 0.0
var damage_sources := {}
var successful_counters := 0
var perfect_deflects := 0
var record_attempted := false
var result_counts := {}
var result_damage_dealt := 0.0
var results_started := false
var control_guide: Label
var combat_notices: CombatNotices
var tutorial: TrainingLesson
var wave_index := 0
var deathblow_marker: DeathblowMarker
var deathblow_roll := 0.0
var execution_buffer := 0.0
const EXECUTION_BUFFER := 0.45
const EXECUTION_REACH := 2.8
const DEATHBLOW_DURATION := 2.4
const DEATHBLOW_IMPACT := 0.9

func _ready() -> void:
	CombatAudio.stop_effects()
	var session := GameSession.current()
	session.prepare_attempt()
	arena_index = session.arena_index
	if session.mode == "campaign": encounter = CampaignCatalog.stage(session.stage_id)
	elif not encounter_id.is_empty(): encounter = CampaignCatalog.boss(encounter_id)
	elif session.mode in ["reflection", "gauntlet", "demo"]: encounter = CampaignCatalog.boss(session.boss_id)
	if not encounter.is_empty(): arena_index = encounter.arena
	ThemeAudio.current().set_context("boss" if not str(encounter.get("boss", "")).is_empty() else "duel")
	build_arena()
	build_fighters()
	configure_encounter()
	if session.mode in ["reflection", "gauntlet", "challenge"]:
		if session.challenge_modifier == "fragile":
			player.max_hp *= 0.65
			player.hp = player.max_hp
		elif session.challenge_modifier == "iron":
			player.hearts = 1
		if session.challenge_modifier == "no_items":
			for id in session.temporary_allowances: session.temporary_allowances[id] = 0
	build_camera()
	build_ui()
	dialogue = CombatDialogue.new()
	add_child(dialogue)
	if not str(encounter.get("boss", "")).is_empty(): dialogue.cue(enemy.ai_style, "intro", true)
	update_control_guide()
	GamePreferences.current().changed.connect(update_control_guide)
	pause_layer = PauseLayer.new()
	pause_layer.match_scene = self
	add_child(pause_layer)
	if session.mode == "gauntlet" and not session.trial_carry.is_empty(): restore_carry(session.trial_carry)
	if session.mode == "tutorial":
		tutorial = TrainingLesson.new()
		tutorial.match_scene = self
		add_child(tutorial)
	else:
		encounter_mechanics = EncounterMechanics.new()
		add_child(encounter_mechanics)
		encounter_mechanics.setup(self)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	update_skill_controls()
	for hud in [arena_label, objective_label]: hud.set_meta("safe_hud", true)
	apply_control_layout()
	GamePreferences.current().changed.connect(apply_control_layout)
	get_viewport().size_changed.connect(apply_control_layout)
	if session.mode == "test" and not session.practice_attack.is_empty():
		enemy.ai_style = "training"
		player.training_invulnerable = true
		enemy.training_invulnerable = true
		objective_label.text = "PRACTICE / " + session.practice_attack.replace("_", " ").capitalize()
	session.restore_checkpoint_scene(self)
	call_deferred("maybe_show_controls_tutorial")

func maybe_show_controls_tutorial() -> void:
	if DisplayServer.get_name() == "headless" or get_tree().current_scene != self or GameSession.current().mode in ["tutorial","demo"]: return
	if not GamePreferences.current().data.controls_tutorial_dismissed and not GameSession.current().controls_tutorial_shown: pause_layer.show_intro()

func apply_control_layout() -> void:
	ControlLayout.apply(self)

func build_arena() -> void:
	arena = ArenaBuilder.new()
	arena.name = "EditableArena"
	add_child(arena)
	arena.encounter_theme = str(encounter.get("boss",""))
	arena.build(arena_index)
	if not encounter.is_empty(): arena.decorate_chapter(int(encounter.get("chapter", 1)))

func switch_arena() -> void:
	if GameSession.current().mode in ["campaign", "reflection", "gauntlet", "tutorial", "demo"]: return
	GameSession.current().prepare_attempt()
	CombatAudio.stop_effects()
	hide_peril_warning()
	if deathblow_tween != null and deathblow_tween.is_valid(): deathblow_tween.kill()
	deathblow_active = false
	deathblow_finished = false
	execution_buffer = 0.0
	posture_execution = false
	camera.fov = 58
	camera.h_offset = 0.0
	arena_index = (arena_index + 1) % 5
	arena.build(arena_index)
	player.global_position = Vector3(0, 0.2, 4)
	enemy.global_position = Vector3(0, 0.2, -2)
	player.reset_for_practice()
	enemy.reset_for_practice()
	game_over = false
	update_combat_panels(0.0)
	status.text = ""
	joystick.release()
	update_camera(0.0)
	arena_label.text = "" + ["EMBER ROOFTOP", "WINDSWEPT REED FIELD", "CELESTIAL COURT", "RAVINE BRIDGE", "ECHO MONASTERY"][arena_index]

func build_fighters() -> void:
	player = Fighter.new()
	player.name = "Player"
	player.is_player = true
	player.position = Vector3(0, 0.2, 4)
	if dev_art_review_enabled():
		player.set_meta("preview_iron_reed_coat", true)
		player.set_meta("preview_iron_reed_armor", true)
	add_child(player)
	var outfit: String = GamePreferences.current().data.outfit
	if GameSession.current().unlocked_bosses.has(outfit):
		player.base_character.set_coat_tint(Color({"veil_dancer": "71527c", "twin_beasts": "768044", "father_memory": "354c72", "ash_demon": "9f3828"}.get(outfit, "a46643")))
	enemy = Fighter.new()
	enemy.name = "Swordsman"
	if str(encounter.get("style", "")) in ["shinobi", "illusion"]: enemy.character_variant = "female"
	enemy.position = Vector3(0, 0.2, -2)
	add_child(enemy)
	player.opponent = enemy
	enemy.opponent = player
	player.damage_received.connect(func(amount): show_damage_notice(player, amount))
	enemy.damage_received.connect(func(amount): show_damage_notice(enemy, amount))
	player.struck.connect(_on_struck)
	enemy.struck.connect(_on_struck)
	player.item_feedback.connect(_on_item_feedback)
	enemy.named_move_announced.connect(_on_item_feedback)
	player.staggered.connect(_on_staggered)
	enemy.staggered.connect(_on_staggered)
	player.eliminated.connect(_on_eliminated)
	enemy.eliminated.connect(_on_eliminated)
	enemy.attack_started.connect(_on_enemy_attack_started)
	if OS.is_debug_build():
		var ai_overlay := preload("res://scripts/ai/debug_overlay.gd").new()
		ai_overlay.actor = enemy
		add_child(ai_overlay)
	if OS.is_debug_build() and OS.has_feature("boss_asset_testing"):
		var metrics := preload("res://scripts/boss_models/device_metrics.gd").new()
		add_child(metrics)
		metrics.setup(self)

func dev_art_review_enabled() -> bool:
	var session := GameSession.current()
	return GameSession.dev_mode_available() and session.dev_boss_test and session.dev_art_candidates

func configure_encounter() -> void:
	if not encounter.is_empty():
		enemy.name = encounter.enemy
		enemy.ai_style = encounter.style
		if encounter.get("boss", "") == "twin_beasts": enemy.set_meta("named_move_style", "twins")
		var offset := float(int(encounter.id) % 3 - 1)
		player.position.x = offset * 1.8
		enemy.position.x = -offset
		if not str(encounter.boss).is_empty(): enemy.visual.scale = Vector3.ONE * 1.1
		if not str(encounter.boss).is_empty(): enemy.set_meta("boss_model_role",str(encounter.boss))
		EnemyAppearance.configure(enemy, enemy.ai_style)
		if dev_art_review_enabled() and enemy.ai_style == "oath":
			load("res://scripts/oath_regalia.gd").apply(enemy)
	var direction := enemy.position - player.position
	player.visual.rotation.y = atan2(-direction.x, -direction.z)
	enemy.visual.rotation.y = atan2(direction.x, direction.z)

func build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ArenaCamera"
	camera.fov = 58
	camera.near = 0.15
	camera.current = true
	add_child(camera)
	update_camera(0.0)

func toggle_lock_on() -> void:
	if game_over: return
	lock_on = not lock_on
	player.target_locked = lock_on
	var offset := camera.global_position - (player.global_position + Vector3.UP * 1.5)
	camera_yaw = atan2(offset.x, offset.z)
	camera_pitch = clampf(atan2(offset.y, Vector2(offset.x, offset.z).length()), -0.15, 1.0)
	camera_dragging = false
	look_pointer = -1
	lock_button.text = "LOCKED" if lock_on else "FREE"
	lock_button.queue_redraw()

func orbit_camera(relative: Vector2) -> void:
	if lock_on or game_over: return
	camera_yaw -= relative.x * 0.006 * float(GamePreferences.current().data.camera_sensitivity)
	camera_pitch = clampf(camera_pitch + relative.y * 0.005 * float(GamePreferences.current().data.camera_sensitivity) * (-1 if GamePreferences.current().data.invert_camera_y else 1), -0.15, 1.0)

func update_camera(delta: float) -> void:
	CombatCamera.update(self, delta)

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var screen_blood := preload("res://scripts/screen_blood.gd").new()
	root.add_child(screen_blood)
	screen_blood.bind(player)
	deathblow_marker = DeathblowMarker.new()
	root.add_child(deathblow_marker)
	deathblow_marker.activated.connect(request_posture_execution)
	deathblow_marker.hide()
	combat_notices = CombatNotices.new()
	combat_notices.camera = camera
	root.add_child(combat_notices)
	build_combat_panel(root, player, "YOU", false)
	build_combat_panel(root, enemy, "SWORDSMAN" if encounter.is_empty() else str(encounter.enemy).to_upper(), true)
	status = Label.new()
	root.add_child(status)
	status.set_anchors_preset(Control.PRESET_CENTER_TOP)
	status.offset_left = -220
	status.offset_right = 220
	status.offset_top = 104
	status.offset_bottom = 150
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_font_size_override("font_size", 28)
	status.add_theme_color_override("font_outline_color", Color("#111111"))
	status.add_theme_constant_override("outline_size", 6)
	arena_label = Label.new()
	arena_label.text = ["EMBER ROOFTOP", "WINDSWEPT REED FIELD", "CELESTIAL COURT", "RAVINE BRIDGE", "ECHO MONASTERY"][arena_index]
	arena_label.visible = bool(GamePreferences.current().data.show_hints)
	arena_label.position = Vector2(24, 20)
	arena_label.add_theme_font_size_override("font_size", 15)
	root.add_child(arena_label)
	var guide := Label.new()
	control_guide = guide
	guide.text = "Drag joystick to move | Tap action buttons to fight"
	guide.hide()
	guide.position = Vector2(24, 260)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.add_theme_font_size_override("font_size", 12)
	root.add_child(guide)
	var menu_button := Button.new()
	menu_button.name = "ReturnToMenu"
	menu_button.text = "MAIN MENU"
	menu_button.set_meta("layout_id", "menu")
	menu_button.position = Vector2(24, 73)
	menu_button.custom_minimum_size = Vector2(120, 32)
	menu_button.add_theme_font_size_override("font_size", 12)
	menu_button.pressed.connect(func(): GameSession.current().open_menu())
	root.add_child(menu_button)
	var pause_button := Button.new()
	pause_button.text = "PAUSE"
	pause_button.set_meta("layout_id", "pause")
	pause_button.position = Vector2(154, 73)
	pause_button.custom_minimum_size = Vector2(80, 32)
	root.add_child(pause_button)
	pause_button.pressed.connect(func(): pause_layer.set_paused(true))
	objective_label = Label.new()
	objective_label.position = Vector2(24, 115)
	objective_label.size = Vector2(320, 90)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.add_theme_font_size_override("font_size", 14)
	objective_label.add_theme_color_override("font_color", Color("#f0d9a5"))
	objective_label.add_theme_color_override("font_outline_color", Color("#111111"))
	objective_label.add_theme_constant_override("outline_size", 4)
	if not encounter.is_empty():
		objective_label.text = ("STAGE %d / " % encounter.id if GameSession.current().mode == "campaign" else "REFLECTION / ") + encounter.title + "\n" + encounter.goal
	root.add_child(objective_label)
	objective_label.visible = GameSession.current().mode == "tutorial" or bool(GamePreferences.current().data.show_hints)
	joystick = DuelJoystick.new()
	joystick.set_meta("layout_id", "joystick")
	root.add_child(joystick)
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 38
	joystick.offset_right = 198
	joystick.offset_top = -208
	joystick.offset_bottom = -48
	make_button(root, "ATTACK", Vector2(-304, -152), "light", 94)
	make_button(root, "DEFLECT", Vector2(-102, -152), "guard", 94)
	make_button(root, "LOCKED", Vector2(-102, -260), "lock_on", 78)
	make_button(root, "DASH", Vector2(-202, -102), "dash", 94)
	make_button(root, "JUMP", Vector2(-302, -252), "jump", 78)
	make_button(root, "HEAL", Vector2(-295, -348), "heal", 74)
	build_skill_controls(root)
	build_results_ui(root)
	threat_label = Label.new()
	root.add_child(threat_label)
	threat_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	threat_label.offset_left = -200
	threat_label.offset_right = 200
	threat_label.offset_top = 153
	threat_label.offset_bottom = 192
	threat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	threat_label.add_theme_font_size_override("font_size", 16)
	threat_label.add_theme_color_override("font_color", Color("#ff7e65"))
	threat_label.add_theme_color_override("font_outline_color", Color("#160d0a"))
	threat_label.add_theme_constant_override("outline_size", 5)
	threat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Screen-space glyph keeps a readable size while following the attacking enemy.
	peril_indicator = Control.new()
	peril_indicator.name = "PerilIndicator"
	peril_indicator.size = Vector2(128, 108)
	peril_indicator.pivot_offset = peril_indicator.size * 0.5
	peril_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(peril_indicator)
	peril_symbol = Label.new()
	peril_symbol.name = "DangerKanji"
	peril_symbol.text = "\u5371"
	peril_symbol.size = peril_indicator.size
	peril_symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	peril_symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	peril_symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peril_symbol.add_theme_font_override("font", preload("res://assets/fonts/PerilGlyph.ttf"))
	peril_symbol.add_theme_font_size_override("font_size", 76)
	peril_symbol.add_theme_color_override("font_color", Color("#ff302c"))
	peril_symbol.add_theme_color_override("font_outline_color", Color(0.22, 0.0, 0.0, 0.95))
	peril_symbol.add_theme_constant_override("outline_size", 6)
	peril_symbol.add_theme_color_override("font_shadow_color", Color(0.06, 0, 0, 0.8))
	peril_symbol.add_theme_constant_override("shadow_offset_x", 2)
	peril_symbol.add_theme_constant_override("shadow_offset_y", 4)
	peril_indicator.add_child(peril_symbol)
	peril_indicator.hide()

func _on_enemy_attack_started(_fighter: Fighter, kind: String) -> void:
	if is_instance_valid(dialogue): dialogue.cue(enemy.ai_style, "effort")
	if game_over or peril_indicator == null: return
	if CombatRules.warning_type(kind).is_empty():
		hide_peril_warning()
		return
	peril_elapsed = 0.0
	peril_indicator.show()
	update_peril_warning(0.0)

func hide_peril_warning() -> void:
	if peril_indicator != null: peril_indicator.hide()
	if threat_label != null: threat_label.text = ""
	peril_elapsed = 0.0

func update_peril_warning(delta: float) -> void:
	var warning := CombatRules.warning_type(enemy.attack_kind)
	var shock := is_instance_valid(encounter_mechanics) and not encounter_mechanics.hazards.is_empty()
	if shock: warning = "SHOCK"
	peril_symbol.text = CombatRules.warning_glyph(warning)
	if game_over or enemy.hearts <= 0 or enemy.combat_locked or enemy.stagger_left > 0.0 or (not shock and ((enemy.attack_done and not enemy.scripted_effect_active) or enemy.attack_left <= 0.0)) or warning.is_empty():
		hide_peril_warning()
		return
	# Stay hidden when the opponent is behind the camera or outside the viewport.
	var point := enemy.global_position + Vector3.UP * 2.95
	if camera.is_position_behind(point):
		peril_indicator.hide()
		threat_label.text = ""
		return
	peril_elapsed += delta
	var screen := camera.unproject_position(point)
	var viewport := get_viewport().get_visible_rect()
	peril_indicator.visible = viewport.has_point(screen)
	if not peril_indicator.visible:
		threat_label.text = ""
		return
	var center := Vector2(clampf(screen.x, 74, viewport.size.x - 74), clampf(screen.y, 118, viewport.size.y - 170))
	peril_indicator.position = center - peril_indicator.size * 0.5
	var pop := 1.0 + 0.32 * exp(-peril_elapsed * 19.0)
	var pulse := 0.035 * sin(peril_elapsed * 26.0)
	peril_indicator.scale = Vector2.ONE if GamePreferences.current().data.reduced_motion else Vector2.ONE * (pop + pulse)
	peril_indicator.modulate.a = 1.0 if shock else minf(1.0, maxf(0.35, enemy.attack_impact_left / 0.07))
	peril_indicator.rotation = 0.0 if GamePreferences.current().data.reduced_motion else 0.025 * sin(peril_elapsed * 34.0)
	threat_label.text = {"THRUST": "THRUST / NEUTRAL DASH TO COUNTER", "SPIN": "SPIN / GUARD OR DEFLECT", "SWEEP": "SWEEP / JUMP TO COUNTER / AGAIN TO STOMP", "GRAB": "GRAB / DASH AWAY", "SHOCK": "SHOCK / LEAVE THE CIRCLE OR JUMP"}.get(warning, "DANGER")
	threat_label.visible = bool(GamePreferences.current().data.show_hints)
	if enemy.ai_style == "oath" and warning == "SHOCK": threat_label.text = "LIGHTNING / JUMP, THEN ATTACK IN AIR"
	if not shock and enemy.peril_windup_left > 0.0: threat_label.text = "PREPARING / " + threat_label.text

func panel_style(color: Color, border: Color = Color("#645943")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style

func build_combat_panel(root: Control, fighter: Fighter, title: String, opponent_panel: bool) -> void:
	var panel := PanelContainer.new()
	root.add_child(panel)
	panel.set_meta("safe_hud", true)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -252
	panel.offset_right = -20
	panel.offset_top = 100 if opponent_panel else 18
	panel.offset_bottom = 166 if opponent_panel else 96
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", panel_style(Color(0.055, 0.065, 0.075, 0.8)))
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 8)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	margin.add_child(rows)
	var heading := HBoxContainer.new()
	rows.add_child(heading)
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_color_override("font_color", Color("#e9ddbf"))
	heading.add_child(name_label)
	var lives := Label.new()
	lives.add_theme_font_size_override("font_size", 12)
	lives.add_theme_color_override("font_color", Color("#e5888b"))
	heading.add_child(lives)
	var health := make_bar(rows, "VITALITY", CombatRules.MAX_HP, Color("#be4f57"), 12)
	var focus: ProgressBar
	if fighter.is_player: focus = make_bar(rows, "FOCUS", 100.0, Color("#67bfc7"), 9)
	var posture_group := VBoxContainer.new()
	root.add_child(posture_group)
	posture_group.set_meta("safe_hud", true)
	posture_group.set_anchors_preset(Control.PRESET_CENTER_TOP if opponent_panel else Control.PRESET_CENTER_BOTTOM)
	posture_group.offset_left = -210
	posture_group.offset_right = 210
	posture_group.offset_top = 22 if opponent_panel else -75
	posture_group.offset_bottom = 70 if opponent_panel else -27
	posture_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var posture := make_bar(posture_group, "", CombatRules.MAX_POSTURE, Color("#d6aa4d"), 17)
	var caption := Label.new()
	caption.text = title + " / POSTURE"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", Color("#efdab0"))
	caption.add_theme_color_override("font_outline_color", Color("#111111"))
	caption.add_theme_constant_override("outline_size", 4)
	posture_group.add_child(caption)
	combat_panels.append({"fighter": fighter, "health": health, "posture": posture, "focus": focus, "lives": lives, "caption": caption, "title": title})
	update_combat_panels(0.0)

func make_bar(parent: Control, caption: String, maximum: float, tint: Color, height: float) -> ProgressBar:
	var row := HBoxContainer.new()
	parent.add_child(row)
	if not caption.is_empty():
		var label := Label.new()
		label.text = caption
		label.visible = bool(GamePreferences.current().data.show_hints)
		label.custom_minimum_size.x = 59
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", Color("#c8c4b8"))
		row.add_child(label)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = maximum
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", panel_style(Color(0.06, 0.065, 0.07, 0.9), Color("#817355")))
	bar.add_theme_stylebox_override("fill", panel_style(tint, tint.lightened(0.15)))
	row.add_child(bar)
	return bar

func update_combat_panels(delta: float) -> void:
	for panel in combat_panels:
		var fighter: Fighter = panel.fighter
		panel.health.max_value = fighter.health_cap()
		panel.posture.max_value = fighter.max_posture
		var bars := [panel.health, panel.posture, panel.focus]
		var values := [fighter.hp, fighter.posture, fighter.focus]
		for i in range(bars.size()):
			var bar: ProgressBar = bars[i]
			if bar == null: continue
			var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
			if not bar.has_meta("original_fill"): bar.set_meta("original_fill", fill.bg_color)
			fill.bg_color = [Color("#ff715b"), Color("#ffed70"), Color("#66e5ff")][i] if GamePreferences.current().data.high_contrast else bar.get_meta("original_fill")
			bar.value = values[i] if delta == 0.0 or fighter.stagger_left > 0 else lerpf(bar.value, values[i], 1.0 - exp(-14.0 * delta))
		var posture: ProgressBar = panel.posture
		posture.modulate = Color("#ff7353") if fighter.posture > fighter.max_posture * 0.75 else Color.WHITE
		var caption: Label = panel.caption
		caption.text = panel.title + (" / DEFEATED" if fighter.hearts <= 0 else (" / SEALED" if fighter.seal_protected else (" / STAGGER" if fighter.stagger_left > 0.0 else " / POSTURE")))
		caption.visible = bool(GamePreferences.current().data.show_hints) or fighter.stagger_left > 0 or fighter.seal_protected
		var lives: Label = panel.lives
		lives.text = ""
		for i in range(CombatRules.STARTING_HEARTS):
			lives.text += "\u25cf  " if i < fighter.hearts else "\u25cb  "

func make_button(root: Control, title_: String, offset: Vector2, action: String, diameter: float) -> void:
	var button := CombatButton.new()
	button.text = title_
	button.set_meta("layout_id", {"light": "attack", "guard": "deflect", "heal": "item_1"}.get(action, action))
	button.icon = UIIcons.get_icon(action)
	root.add_child(button)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + diameter
	button.offset_bottom = offset.y + diameter
	if action == "lock_on":
		lock_button = button
		button.tooltip_text = "Tap to toggle lock-on. When unlocked, drag the right side of the screen to move the camera."
		button.button_down.connect(toggle_lock_on)
	elif action == "guard":
		button.button_down.connect(func(): set_guard_source("touch", true))
		button.button_up.connect(func(): set_guard_source("touch", false))
		button.cancelled.connect(func(): set_guard_source("touch", false))
	elif action == "jump": button.button_down.connect(func(): player.command("jump"))
	elif action == "heal":
		heal_button = button
		button.button_down.connect(func(): use_item_slot(0))
	elif action == "light":
		light_button = button
		button.button_down.connect(begin_player_light)
		button.button_up.connect(release_player_light)
		button.cancelled.connect(func(): attack_sources.erase("touch"); player.cancel_light_input())
	elif action == "dash":
		dash_button = button
		button.button_down.connect(dash_player)
	elif action == "arena": button.pressed.connect(switch_arena)
	elif action == "restart": button.pressed.connect(restart_attempt)
	else: button.button_down.connect(func(): player.command(action))

func _input(event: InputEvent) -> void:
	if results_started: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and not event.pressed: camera_dragging = false
	if event is InputEventMouseMotion and camera_dragging and not lock_on:
		orbit_camera(event.relative)
		get_viewport().set_input_as_handled()
	if event is InputEventScreenDrag and event.index == look_pointer:
		orbit_camera(event.relative)
		get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and not event.pressed and event.index == look_pointer:
		look_pointer = -1
		get_viewport().set_input_as_handled()
	if not GamePreferences.current().capture_action.is_empty(): return
	# Own a world-click until release, even if released over a GUI control.
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and mouse_attack:
			mouse_attack = false
			release_player_light("mouse")
		elif event.button_index == MOUSE_BUTTON_RIGHT and mouse_guard:
			mouse_guard = false
			set_guard_source("mouse", false)
	if event is InputEventKey and not event.echo:
		if event.pressed and event.keycode == KEY_ESCAPE:
			pause_layer.set_paused(not get_tree().paused)
			get_viewport().set_input_as_handled()
		elif event.pressed and event.keycode == KEY_R: restart_attempt()
		elif event.pressed and event.keycode == KEY_T: switch_arena()
		else:
			for action in GamePreferences.KEYS:
				if event.keycode == GamePreferences.current().key(action):
					if not action.begins_with("move_"): dispatch_action(action, event.pressed, "key")
					get_viewport().set_input_as_handled()
					break
	if event is InputEventJoypadButton:
		var actions := {JOY_BUTTON_A: "jump", JOY_BUTTON_B: "dash", JOY_BUTTON_X: "attack", JOY_BUTTON_Y: "heavy", JOY_BUTTON_LEFT_SHOULDER: "guard", JOY_BUTTON_RIGHT_SHOULDER: "lock_on", JOY_BUTTON_DPAD_LEFT: "art_1", JOY_BUTTON_DPAD_UP: "art_2", JOY_BUTTON_DPAD_RIGHT: "art_3", JOY_BUTTON_DPAD_DOWN: "item_1", JOY_BUTTON_RIGHT_STICK: "item_2"}
		if actions.has(event.button_index):
			dispatch_action(actions[event.button_index], event.pressed, "pad")
			get_viewport().set_input_as_handled()

func dispatch_action(action: String, pressed: bool, source: String) -> void:
	if action == "attack":
		if pressed: begin_player_light(source)
		else: release_player_light(source)
	elif action == "guard": set_guard_source(source, pressed)
	elif action in ["art_1","art_2","art_3"]:
		player.command("art" if pressed else "art_release",{"slot":int(action.right(1))-1})
	elif pressed:
		match action:
			"jump", "heavy": player.command(action)
			"dash": dash_player()
			"deathblow": request_posture_execution()
			"lock_on": toggle_lock_on()
			"item_1", "item_2": use_item_slot(0 if action == "item_1" else 1)
			"art_1", "art_2", "art_3": player.command("art", {"slot": int(action.right(1)) - 1})

func _unhandled_input(event: InputEvent) -> void:
	if results_started: return
	if not lock_on and event is InputEventScreenTouch and event.pressed and look_pointer == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
		look_pointer = event.index
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		camera_dragging = event.pressed
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton or not event.pressed or event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event.button_index == MOUSE_BUTTON_LEFT:
		mouse_attack = true
		begin_player_light("mouse")
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		mouse_guard = true
		set_guard_source("mouse", true)

func set_guard_source(source: String, pressed: bool) -> void:
	if pressed: guard_sources[source] = true
	else: guard_sources.erase(source)
	hold_guard = not guard_sources.is_empty()
	if hold_guard: player.command("guard_down")
	else: player.command("guard_up")

func use_item_slot(slot: int) -> void:
	var slots := GameSession.current().item_slots
	if slot >= 0 and slot < slots.size() and slots[slot] != "": player.command("item", {"id": str(slots[slot])})

func build_skill_controls(root: Control) -> void:
	item_buttons.append(heal_button)
	var second := CombatButton.new()
	second.set_meta("layout_id", "item_2")
	root.add_child(second)
	second.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	second.offset_left = -385
	second.offset_right = -311
	second.offset_top = -348
	second.offset_bottom = -274
	second.button_down.connect(func(): use_item_slot(1))
	item_buttons.append(second)
	for slot in range(3):
		var button := CombatButton.new()
		button.set_meta("layout_id", "art_%d" % (slot + 1))
		root.add_child(button)
		button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		button.offset_left = 265 + slot * 92
		button.offset_right = button.offset_left + 82
		button.offset_top = -205
		button.offset_bottom = -123
		button.button_down.connect(func(): player.command("art", {"slot": slot}))
		button.button_up.connect(func(): player.command("art_release",{"slot":slot}))
		button.cancelled.connect(func(): player.command("art_cancel"))
		art_buttons.append(button)
	buffs_label = Label.new()
	root.add_child(buffs_label)
	buffs_label.position = Vector2(24, 215)
	buffs_label.add_theme_font_size_override("font_size", 15)
	buffs_label.add_theme_color_override("font_outline_color", Color.BLACK)
	buffs_label.add_theme_constant_override("outline_size", 4)
	buffs_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

func update_skill_controls() -> void:
	var session := GameSession.current()
	for slot in range(item_buttons.size()):
		var button := item_buttons[slot]
		var id := str(session.item_slots[slot])
		button.visible = id != ""
		button.icon = UIIcons.get_icon(id) if id != "" else null
		button.text = "%s %d" % [SkillCatalog.ITEMS[id].short, session.available_item(id)] if id != "" else "EMPTY"
		button.tooltip_text = str(SkillCatalog.ITEMS[id].description) if id != "" else "Equip an item in Campaign / Supplies / Equipment."
		button.cooldown = player.item_cooldown / SkillCatalog.ITEM_COOLDOWN
		button.charge = 1.0 - player.healing_left / float(SkillCatalog.ITEMS[id].cast) if id != "" and player.healing_left > 0 and player.pending_item == id else 0.0
		button.queue_redraw()
	for slot in range(art_buttons.size()):
		var button := art_buttons[slot]
		var id := str(session.art_slots[slot])
		button.visible = SkillCatalog.ARTS.has(id)
		button.icon = UIIcons.get_icon(id) if SkillCatalog.ARTS.has(id) else null
		button.text = "%d / EMPTY" % (slot + 1)
		button.cooldown = 0.0
		button.modulate = Color.WHITE
		if SkillCatalog.ARTS.has(id):
			var art: Dictionary = SkillCatalog.ARTS[id]
			var short_name := {"whirlwind": "WHIRL", "piercing_gale": "GALE", "iron_descent": "DESCENT", "flowing_edge": "FLOW", "ash_reversal": "REVERSAL"}
			button.text = "%d %s" % [slot + 1,short_name.get(id, {"spear_pierce":"PIERCE","spear_reaping":"REAP","spear_drive":"DRIVE","hammer_crash":"IRONFALL","hammer_wheel":"WHEEL","hammer_quake":"QUAKE","one_mind":"ONE MIND","mortal_draw":"DRAW"}.get(id,id.to_upper()))]
			if id == "one_mind" and player.art_preparing: button.text = "RELEASE"
			button.tooltip_text = "%s / %d Focus / %ds cooldown\n%s" % [art.name, art.focus, art.cooldown, art.description]
			button.cooldown = float(player.art_cooldowns.get(id, 0)) / float(art.cooldown)
			button.modulate = Color("#889096") if player.focus < float(art.focus) else Color.WHITE
		button.queue_redraw()
	buffs_label.text = "%s / %.1fs" % [SkillCatalog.ITEMS[player.buff_id].short, player.buff_left] if player.buff_left > 0 else ""
	if not game_over and enemy.deathblow_available() and player.global_position.distance_to(enemy.global_position) <= 2.8:
		status.text = "DEATHBLOW"
		status_left = 0.4
		light_button.text = "FINISH"
	else: light_button.text = "ATTACK"
	update_deathblow_marker()

func update_deathblow_marker() -> void:
	deathblow_marker.visible = enemy.deathblow_available() and not game_over
	if not deathblow_marker.visible: return
	var point := (enemy.visual.get_node("UpperBody") as Node3D).global_position + Vector3.UP * 0.6
	var creature: Node3D = enemy.visual.get_node_or_null("Creature")
	if creature != null: point = creature.to_global(Vector3(0, 0.65, 0))
	if camera.is_position_behind(point): deathblow_marker.hide(); return
	var screen := camera.unproject_position(point)
	if not get_viewport().get_visible_rect().has_point(screen): deathblow_marker.hide(); return
	deathblow_marker.position = screen - deathblow_marker.size * 0.5
	deathblow_marker.actionable = execution_target_in_reach()
	deathblow_marker.tooltip_text = "Deathblow" if deathblow_marker.actionable else "Move closer with a clear path to finish"
	deathblow_marker.remaining = enemy.stagger_left / CombatRules.DEATHBLOW_WINDOW
	deathblow_marker.pulse = 0.0 if GamePreferences.current().data.reduced_motion else fight_seconds * 14
	deathblow_marker.queue_redraw()

func execution_target_in_reach() -> bool:
	if not enemy.deathblow_available(): return false
	var offset := enemy.global_position - player.global_position
	if Vector2(offset.x, offset.z).length() > EXECUTION_REACH or absf(offset.y) > 1.25: return false
	var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP, enemy.global_position + Vector3.UP, 1)
	ray.exclude = [player.get_rid(), enemy.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func request_posture_execution() -> bool:
	if GameSession.current().mode == "tutorial" and is_instance_valid(tutorial) and not tutorial.allows_deathblow(): return false
	if game_over or get_tree().paused or not execution_target_in_reach(): return false
	execution_buffer = EXECUTION_BUFFER
	try_posture_execution()
	return true

func try_posture_execution() -> bool:
	if GameSession.current().mode == "tutorial" and is_instance_valid(tutorial) and not tutorial.allows_deathblow(): return false
	if game_over or get_tree().paused or not execution_target_in_reach(): return false
	if player.hearts <= 0 or player.combat_locked or player.stagger_left > 0 or player.special_hit_left > 0 or player.reaction_left > 0 or player.healing_left > 0 or player.dash_left > 0: return false
	# The posture-breaking blow may finish directly from its recovery frames.
	if player.attack_left > 0 and not player.attack_done: return false
	execution_buffer = 0.0
	posture_execution = true
	game_over = true
	player.journal.record("posture_execution", {"hearts": enemy.hearts})
	begin_deathblow()
	return true

func movement_input() -> Vector2:
	var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var prefs := GamePreferences.current()
	var wasd := Vector2(float(Input.is_physical_key_pressed(prefs.key("move_right"))) - float(Input.is_physical_key_pressed(prefs.key("move_left"))), float(Input.is_physical_key_pressed(prefs.key("move_back"))) - float(Input.is_physical_key_pressed(prefs.key("move_forward"))))
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var stick := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_Y))
		if stick.length() > 0.2: wasd += stick * ((stick.length() - 0.2) / 0.8)
	return (keyboard + wasd).limit_length(1.0) if keyboard.length() > 0.0 or wasd.length() > 0.0 else joystick.value

func world_movement(axis: Vector2) -> Vector2:
	var right := camera.global_basis.x
	right.y = 0.0
	var back := camera.global_basis.z
	back.y = 0.0
	var direction: Vector3 = right.normalized() * axis.x + back.normalized() * axis.y
	return Vector2(direction.x, direction.z)

func dash_player() -> void:
	player.command("dash", {"direction": world_movement(movement_input())})

func begin_player_light(source := "touch") -> void:
	if attack_sources.has(source): return
	attack_sources[source] = true
	if attack_sources.size() > 1: return
	if not player.lightning.charged and request_posture_execution(): return
	player.move_axis = world_movement(movement_input())
	player.command("light_down")

func release_player_light(source := "touch") -> void:
	attack_sources.erase(source)
	if not attack_sources.is_empty(): return
	player.move_axis = world_movement(movement_input())
	player.command("light_up")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		release_combat_inputs()
		if not results_started and is_instance_valid(pause_layer) and GamePreferences.current().data.pause_unfocused: pause_layer.set_paused(true)

func release_combat_inputs() -> void:
	execution_buffer = 0.0
	camera_dragging = false
	look_pointer = -1
	attack_sources.clear()
	guard_sources.clear()
	mouse_attack = false
	mouse_guard = false
	hold_guard = false
	joystick.release()
	player.cancel_light_input()
	player.command("art_cancel")
	player.end_guard()
	for button in find_children("*", "Control", true, false):
		if button is CombatButton:
			button.pointer = -1
			button.set_held(false)

func restart_attempt() -> void:
	GameSession.current().retry_attempt()

func _process(delta: float) -> void:
	if results_started: return
	if GameSession.current().mode == "test" and not GameSession.current().practice_attack.is_empty() and not game_over:
		practice_clock -= delta
		if practice_clock <= 0 and enemy.attack_left <= 0:
			practice_clock = 3.0
			enemy.start_attack(GameSession.current().practice_attack)
	if not lock_on:
		var pads := Input.get_connected_joypads()
		if not pads.is_empty():
			var look := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
			if look.length() > 0.18: orbit_camera(look * delta * 300)
	if execution_buffer > 0:
		if not enemy.deathblow_available() or game_over: execution_buffer = 0.0
		else:
			try_posture_execution()
			execution_buffer = maxf(0, execution_buffer - delta)
	if not game_over: fight_seconds += delta
	control_guide.visible = false
	arena_label.visible = bool(GamePreferences.current().data.show_hints)
	objective_label.visible = bool(GamePreferences.current().data.show_hints) or GameSession.current().mode == "tutorial" or enemy.seal_protected or (GameSession.current().mode == "test" and not GameSession.current().practice_attack.is_empty())
	update_skill_controls()
	if hold_guard and attack_sources.is_empty() and not game_over: player.begin_guard()
	player.move_axis = Vector2.ZERO if game_over else world_movement(movement_input())
	dash_button.text = "ROLL" if player.prone_waiting or player.roll_recovery_left > 0 else "DASH"
	dash_button.cooldown = 0.0 if player.prone_waiting else player.dash_cooldown / CombatRules.DASH_COOLDOWN
	dash_button.queue_redraw()
	light_button.charge = minf(1.0, player.hold_time / CombatRules.HOLD_THRUST_TIME) if player.light_pending else 0.0
	light_button.queue_redraw()
	if not deathblow_active and not deathblow_finished: update_camera(delta)
	update_peril_warning(delta)
	update_combat_panels(delta)
	if not game_over:
		status_left = maxf(0.0, status_left - delta)
		status.modulate.a = minf(1.0, status_left * 3.0)

func update_control_guide() -> void:
	control_guide.text = "Drag joystick to move | Tap Attack to slash; hold to thrust\nTap Defend to deflect; hold to block | Tap Jump or Dash to evade"

func show_damage_notice(victim: Fighter, amount: float) -> void:
	if results_started: return
	if victim == enemy: result_damage_dealt += amount
	if victim == player:
		damage_taken += amount
		var source := enemy.attack_kind if not enemy.attack_kind.is_empty() else "hazard"
		damage_sources[source] = float(damage_sources.get(source, 0)) + amount
	if victim == enemy and is_instance_valid(dialogue): dialogue.cue(enemy.ai_style, "hurt")
	if is_instance_valid(combat_notices): combat_notices.show_notice(victim, "-%d" % roundi(amount), victim == player)

func _on_struck(victim: Fighter, result: String) -> void:
	if results_started: return
	if victim == player and result in ["DEFLECT","BLOCK","MIKIRI","DODGE"]:
		result_counts[result] = int(result_counts.get(result,0))+1
	if victim == player and GameSession.current().mode == "test" and not GameSession.current().practice_attack.is_empty() and GamePreferences.current().data.practice_feedback:
		var help: String = {"sweep": "Jump at the white glint; jump again nearby to counter.", "thrust": "Neutral dash near impact for Mikiri, or time a deflect.", "grab": "Dodge out of the grab; blocking cannot stop it."}.get(GameSession.current().practice_attack, "Tap deflect near impact. Holding guard blocks instead.")
		objective_label.text = ("COUNTER SUCCESS / " + result) if result in ["DEFLECT", "MIKIRI", "DODGE"] else (result + " / " + help)
	if victim == player and result in ["DEFLECT", "MIKIRI", "DODGE"]: successful_counters += 1
	if victim == player and result == "DEFLECT": perfect_deflects += 1
	if victim == enemy and result == "LIGHTNING RETURN": result_counts["LIGHTNING RETURN"] = int(result_counts.get("LIGHTNING RETURN",0))+1
	if game_over or result.is_empty() or result == "HIT": return
	if result.begins_with("SEALED"):
		_on_item_feedback(result)
		return
	var adverse := victim == player and result not in ["DEFLECT", "MIKIRI", "DODGE"] or victim == enemy and result in ["DEFLECT", "BLOCK", "MIKIRI", "DODGE"]
	var actor := player if adverse else enemy
	var message: String = {"DEFLECT": "ATTACK DEFLECTED", "BLOCK": "ATTACK BLOCKED", "DODGE": "MISSED"}.get(result, result) if victim == enemy else result
	combat_notices.show_notice(actor, message, adverse)

func _on_eliminated(victim: Fighter) -> void:
	if game_over: return
	game_over = true
	hide_peril_warning()
	status.modulate.a = 1.0
	if victim == enemy:
		if is_instance_valid(dialogue): dialogue.cue(enemy.ai_style, "defeat", true)
		begin_deathblow()
	else:
		player.combat_locked = true
		enemy.clear_actions()
		enemy.combat_locked = true
		enemy.anim_player.play("idle", 0.1)
		status.text = "DEFEAT"
		show_results(false)

func begin_deathblow() -> void:
	deathblow_active = true
	deathblow_finished = false
	deathblow_impact_done = false
	execution_outcome_applied = false
	execution_took_heart = false
	execution_is_pvp = GameSession.current().is_pvp_mode()
	joystick.release()
	hold_guard = false
	deathblow_start = player.global_position
	deathblow_forward = enemy.global_position - player.global_position
	deathblow_forward.y = 0.0
	if deathblow_forward.length_squared() < 0.01: deathblow_forward = -player.visual.global_basis.z
	deathblow_forward = deathblow_forward.normalized()
	# Scale only the locked execution staging, not normal attack reach.
	var execution_spacing := 1.15 * maxf(player.visual.scale.x, enemy.visual.scale.x)
	deathblow_target = enemy.global_position - deathblow_forward * execution_spacing
	deathblow_target.y = enemy.global_position.y
	player.lock_for_deathblow(false)
	enemy.lock_for_deathblow(true)
	if posture_execution and not execution_is_pvp: apply_execution_outcome()
	player.visual.rotation.y = atan2(-deathblow_forward.x, -deathblow_forward.z)
	enemy.visual.rotation.y = atan2(deathblow_forward.x, deathblow_forward.z)
	deathblow_camera_start = camera.global_position
	deathblow_marker.hide()
	deathblow_roll = 0
	status.text = "DEATHBLOW"
	status.add_theme_color_override("font_color", Color("#ef9c7e"))
	threat_label.text = ""
	hide_peril_warning()
	update_combat_panels(0.0)
	deathblow_tween = create_tween()
	deathblow_tween.tween_method(update_deathblow, 0.0, DEATHBLOW_DURATION, DEATHBLOW_DURATION)
	deathblow_tween.tween_callback(finish_deathblow)

func update_deathblow(elapsed: float) -> void:
	if not deathblow_active: return
	player.global_position = deathblow_start.lerp(deathblow_target, smoothstep(0.0, 0.28, elapsed))
	var center := (player.global_position + enemy.global_position) * 0.5
	var right := deathblow_forward.cross(Vector3.UP).normalized()
	var desired := center - deathblow_forward * 3.6 + right * 3.3 + Vector3.UP * 2.7
	var focus := center + Vector3.UP * 1.15
	var ray := PhysicsRayQueryParameters3D.create(focus, desired)
	ray.exclude = [player.get_rid(), enemy.get_rid()]
	var hit := CombatCamera.obstruction(get_world_3d().direct_space_state, ray)
	if not hit.is_empty(): desired = hit.position + hit.normal * 0.25
	var framing := smoothstep(0.0, 0.6, elapsed)
	camera.global_position = deathblow_camera_start.lerp(desired, framing)
	camera.fov = lerpf(58.0, 48.0, framing)
	camera.look_at(focus)
	if not GamePreferences.current().data.reduced_motion: camera.rotate_object_local(Vector3.BACK, deg_to_rad(-5.5) * sin(minf(1, elapsed / DEATHBLOW_DURATION) * PI))
	if elapsed >= DEATHBLOW_IMPACT and not deathblow_impact_done:
		deathblow_impact_done = true
		apply_execution_outcome()
		var point := enemy.hurt_volume.global_position + right * 0.15
		CombatEffects.burst(self, point, "DEATHBLOW")
		CombatAudio.play("deathblow")
		CombatEffects.flash(self, point, CombatEffects.FLASH, Color("#ffd6a2"), 1.5, 0.22)
	if deathblow_impact_done and not GamePreferences.current().data.reduced_motion:
		camera.h_offset = sin(elapsed * 85.0) * 0.045 * maxf(0.0, 1.0 - (elapsed - DEATHBLOW_IMPACT) / 0.25)

func apply_execution_outcome() -> void:
	if not posture_execution or execution_outcome_applied: return
	execution_outcome_applied = true
	if execution_is_pvp:
		enemy.hp = maxf(0, enemy.hp - enemy.health_cap() * PVP_DEATHBLOW_DAMAGE_RATIO)
		if enemy.hp > 0: return
	# Single player takes a heart immediately; PvP gets here only on HP depletion.
	execution_took_heart = true
	enemy.hearts = maxi(0, enemy.hearts - 1)
	enemy.hp = 0.0
	if enemy.ai_style == "oath" and enemy.hearts > 0:
		enemy.oath_phase_pending = BossMovesets.encounter_phase(enemy)
	enemy.lost_heart.emit(enemy)
	if enemy.hearts <= 0: enemy.eliminated.emit(enemy)

func finish_deathblow() -> void:
	if not deathblow_active: return
	if posture_execution and enemy.hearts > 0:
		posture_execution = false
		deathblow_active = false
		deathblow_finished = false
		game_over = false
		camera.h_offset = 0.0
		camera.fov = 58.0
		for fighter in [player, enemy]:
			fighter.combat_locked = false
			fighter.clear_actions()
			fighter.restore_standing_pose()
			fighter.velocity = Vector3.ZERO
		if execution_took_heart:
			enemy.buff_id = ""
			enemy.buff_left = 0.0
			enemy.hp = enemy.health_cap()
		enemy.posture = 0.0
		enemy.ai_clock = 0.9
		player.global_position = enemy.global_position - deathblow_forward * 2.2
		attack_sources.clear()
		guard_sources.clear()
		hold_guard = false
		status.text = "HEART TAKEN" if execution_took_heart else "DEATHBLOW / VITALITY DAMAGE"
		status_left = 1.3
		return
	if advance_wave(): return
	posture_execution = false
	deathblow_active = false
	deathblow_finished = true
	camera.h_offset = 0.0
	player.anim_player.play("idle", 0.12)
	# Retain the collapsed enemy pose until the match is reset.
	enemy.anim_player.seek(DEATHBLOW_DURATION, true)
	enemy.anim_player.pause()
	status.text = "VICTORY"
	status.add_theme_color_override("font_color", Color("#ffe4a1"))
	var session := GameSession.current()
	if not session.boss_id.is_empty() and session.mode == "seasonal":
		session.record_boss_defeat(session.boss_id, session.mode)
	show_results(true)

func _on_staggered(victim: Fighter) -> void:
	if game_over: return
	if victim == enemy: execution_buffer = 0.0
	combat_notices.show_notice(victim, "STAGGER", victim == player)

func _on_item_feedback(message: String) -> void:
	if not results_started and message == "HEAD STOMP": result_counts["HEAD STOMP"] = int(result_counts.get("HEAD STOMP",0))+1
	if game_over: return
	status.text = message
	status_left = 1.5
	status.add_theme_color_override("font_color", Color("#b3e6bf"))

func build_results_ui(root: Control) -> void:
	results_panel = preload("res://scenes/ui/results/BattleResults.tscn").instantiate()
	root.add_child(results_panel)
	results_title = results_panel.title_label
	results_detail = results_panel.detail_label
	results_next = results_panel.next_button
	results_retry_save = results_panel.retry_save
	results_panel.action_requested.connect(result_action)

func result_action(id: String) -> void:
	var session := GameSession.current()
	match id:
		"retry": restart_attempt()
		"save": show_results(true)
		"next":
			if session.mode == "demo": session.next_demo_round()
			elif session.mode == "gauntlet": session.next_trial_round(capture_carry(), fight_seconds, perfect_deflects)
			else: session.start_campaign_stage(session.stage_id + 1)
		"selection":
			session.menu_destination = "campaign" if session.mode == "campaign" else ("demo" if session.mode == "demo" else "reflections")
			session.open_menu()
		"menu": session.open_menu()

func show_results(won: bool) -> void:
	game_over = true
	release_combat_inputs()
	for actor in [player,enemy]:
		actor.combat_locked = true
		actor.move_axis = Vector2.ZERO
		actor.velocity = Vector3.ZERO
	if is_instance_valid(encounter_mechanics): encounter_mechanics.set_process(false)
	if is_instance_valid(dialogue):
		dialogue.set_process(false)
		dialogue.hide()
		dialogue.voice.stop()
	results_panel.set_meta("won",won)
	call_deferred("append_combat_summary")
	var session := GameSession.current()
	if session.mode not in ["campaign", "reflection", "gauntlet", "tutorial", "challenge", "demo", "single_player", "test"]: return
	results_panel.show()
	results_title.text = "VICTORY" if won else "DEFEATED"
	results_next.hide()
	results_retry_save.hide()
	if session.mode == "demo":
		results_title.text = "VICTORY" if won else "DEFEATED"
		results_detail.text = "Presentation fight. No rewards, unlocks, records or saved supplies spent."
		if won and session.trial_index+1 < session.trial_bosses.size():
			results_next.text = "Fight The Last Oath"; results_next.show()
		return
	if session.mode in ["single_player","test"]:
		results_detail.text = "Practice encounter. No progression rewards."
		return
	if not won:
		session.clear_checkpoint()
		results_detail.text = "The trial restarts from its first boss." if session.mode == "gauntlet" else "Try again when you are ready."
		return
	if session.mode == "challenge":
		var error := session.record_boss_defeat(session.boss_id, "seasonal")
		results_detail.text = "Reflection and outfit tint unlocked. No owned inventory spent." if error == OK else "Unlock could not be saved. Retry saving by reopening the results."
		if error != OK: results_retry_save.show()
		return
	if session.mode == "tutorial":
		results_title.text = "TRAINING COMPLETE"
		results_detail.text = "You practiced the core mechanics. Training grants no rewards and uses only temporary supplies."
		return
	if session.mode == "gauntlet":
		var last := session.trial_index + 1 == session.trial_bosses.size()
		results_title.text = "TRIAL COMPLETE" if last else "BOSS %d CLEARED" % (session.trial_index + 1)
		results_detail.text = "No rewards or actual inventory used. Hearts, vitality, Focus and remaining temporary supplies carry forward."
		if last:
			session.clear_checkpoint()
			if not record_attempted:
				record_attempted = true
				OfflineRecords.current().record_clear(session.record_key("trial:" + ",".join(session.trial_bosses)), session.trial_elapsed + maxf(0.01, fight_seconds), session.trial_deflects + perfect_deflects)
		else:
			results_next.text = "Next Boss"
			results_next.show()
		return
	if session.mode == "reflection":
		if session.dev_boss_test:
			results_detail.text = "Dev boss test complete. No rewards, unlocks or saved records."
			return
		results_detail.text = "Memory complete. Free retries, no rewards. Your inventory is unchanged."
		if not record_attempted:
			record_attempted = true
			var error := OfflineRecords.current().record_clear(session.record_key("reflection:" + session.boss_id), maxf(0.01, fight_seconds), perfect_deflects)
			if error != OK: results_detail.text += " Personal record could not be saved."
		results_detail.text += "\nTime %.1fs / Perfect deflects %d" % [fight_seconds, perfect_deflects]
		return
	if campaign_result.is_empty() or campaign_result.error != OK: campaign_result = session.record_campaign_win(performance_score())
	if campaign_result.error != OK:
		results_detail.text = "Progress could not be saved. Your rewards have not been granted. Retry saving before continuing."
		results_retry_save.show()
		return
	if not session.boss_id.is_empty() and campaign_result.get("memory_error", OK) != OK:
		campaign_result.memory_error = session.record_boss_defeat(session.boss_id, "campaign")
	results_detail.text = "Stage complete! +%d credits / +%d skill points" % [campaign_result.credits, campaign_result.skill_points] if campaign_result.first_clear else "Stage complete. First-clear rewards already collected."
	session.clear_checkpoint()
	if campaign_result.first_clear:
		results_detail.text += " / +%d XP" % int(campaign_result.get("xp", 0))
		if not str(campaign_result.get("art", "")).is_empty(): results_detail.text += "\nArt learned: " + str(SkillCatalog.ARTS[campaign_result.art].name)
	if not session.boss_id.is_empty():
		if campaign_result.get("memory_error", OK) == OK:
			results_detail.text += "\nReflection unlocked: " + encounter.title
		else:
			results_detail.text += "\nVictory saved. Reflection unlock could not be saved yet."
			results_retry_save.show()
	if session.stage_id < CampaignCatalog.STAGES.size(): results_next.show()
	else: results_detail.text += "\nThe Last Oath is broken. Campaign complete."
	if not str(encounter.get("lore", "")).is_empty(): results_detail.text += "\n" + str(encounter.lore)

func capture_carry() -> Dictionary:
	return {"hp": player.hp, "posture": player.posture, "hearts": player.hearts, "focus": player.focus, "buff_id": player.buff_id, "buff_left": player.buff_left, "cooldowns": player.art_cooldowns.duplicate(), "item_cooldown": player.item_cooldown}

func advance_wave() -> bool:
	var waves: Array = encounter.get("waves", [])
	if wave_index + 1 >= waves.size() or (not str(encounter.get("boss", "")).is_empty() and encounter.get("boss") != "twin_beasts"): return false
	wave_index += 1
	var point := enemy.global_position
	enemy.queue_free()
	enemy = Fighter.new()
	enemy.name = "Reinforcement"
	enemy.ai_style = str(waves[wave_index])
	if encounter.get("boss", "") == "twin_beasts":
		enemy.set_meta("named_move_style", "twins")
		enemy.set_meta("beast_wave", wave_index)
		enemy.set_meta("boss_model_role","twin_beasts")
	enemy.position = point
	add_child(enemy)
	EnemyAppearance.configure(enemy, enemy.ai_style)
	enemy.opponent = player
	player.opponent = enemy
	enemy.damage_received.connect(func(amount): show_damage_notice(enemy, amount))
	enemy.struck.connect(_on_struck)
	enemy.staggered.connect(_on_staggered)
	enemy.eliminated.connect(_on_eliminated)
	enemy.attack_started.connect(_on_enemy_attack_started)
	combat_panels[1].fighter = enemy
	combat_panels[1].title = enemy.ai_style.to_upper()
	player.combat_locked = false
	player.clear_actions()
	player.restore_standing_pose()
	player.global_position = point - deathblow_forward * 3
	enemy.ai_clock = 1.0
	enemy.visual.rotation.y = atan2(deathblow_forward.x, deathblow_forward.z)
	game_over = false
	posture_execution = false
	deathblow_active = false
	deathblow_finished = false
	camera.fov = 58
	camera.h_offset = 0
	status.text = "REINFORCEMENTS / %d OF %d" % [wave_index + 1, waves.size()]
	status_left = 2
	objective_label.text = str(encounter.goal) + "\nOpponent %d of %d" % [wave_index + 1, waves.size()]
	if GameSession.current().save_checkpoint(self) != OK: _on_item_feedback("Checkpoint could not be saved.")
	release_combat_inputs()
	return true

func restore_carry(carry: Dictionary) -> void:
	player.buff_id = carry.buff_id
	player.buff_left = carry.buff_left
	player.hp = minf(player.health_cap(), carry.hp)
	player.posture = carry.posture
	player.hearts = carry.hearts
	player.focus = carry.focus
	player.art_cooldowns = carry.cooldowns.duplicate()
	player.item_cooldown = carry.item_cooldown

func performance_score() -> float:
	var survival := 1.0 - clampf(damage_taken / (player.max_hp * 3.0), 0, 1)
	var technique := clampf(float(successful_counters) / 12.0, 0, 1)
	return survival * 0.65 + technique * 0.35

func append_combat_summary() -> void:
	if not is_inside_tree() or not results_panel.is_inside_tree() or not results_panel.visible: return
	var session := GameSession.current()
	var won := bool(results_panel.get_meta("won",false))
	var mode_name: String = {"campaign":"Campaign - Stage %02d" % session.stage_id,"reflection":"Reflection of Strength","demo":"Presentation Fight","gauntlet":"Trial - Boss %d of %d" % [session.trial_index+1,session.trial_bosses.size()],"tutorial":"Guided Training","challenge":"Seasonal Challenge"}.get(session.mode,"Practice Encounter")
	if session.dev_boss_test: mode_name = "Dev Practice Encounter"
	var opponent_name := str(encounter.get("title",encounter.get("enemy","Swordsman")))
	var counters := int(result_counts.get("MIKIRI",0))+int(result_counts.get("DODGE",0))+int(result_counts.get("HEAD STOMP",0))+int(result_counts.get("LIGHTNING RETURN",0))
	var data := {"won":won,"title":results_title.text,"identity":opponent_name+" - "+mode_name,
		"stats":[{"label":"Battle duration","value":BattleResults.duration(fight_seconds)},{"label":"Perfect deflects","value":perfect_deflects},{"label":"Successful counters","value":counters},{"label":"Damage received","value":roundi(damage_taken)}],
		"details":["Damage dealt: %d" % roundi(result_damage_dealt),"Normal blocks: %d" % int(result_counts.get("BLOCK",0)),"Mikiri counters: %d" % int(result_counts.get("MIKIRI",0)),"Sweep head stomps: %d" % int(result_counts.get("HEAD STOMP",0)),"Lightning returns: %d" % int(result_counts.get("LIGHTNING RETURN",0)),"Hearts remaining: %d" % player.hearts],
		"next":results_next.visible,"next_label":results_next.text,"save_failed":results_retry_save.visible}
	var largest := ""
	for kind in damage_sources:
		data.details.append("%s: %d damage" % [str(kind).replace("_"," ").capitalize(),roundi(damage_sources[kind])])
		if largest.is_empty() or float(damage_sources[kind]) > float(damage_sources[largest]): largest = kind
	if not largest.is_empty():
		data.analysis = "Largest damage source: "+largest.replace("_"," ").capitalize()
		data.coaching = result_coaching(largest)
	data.rewards = []
	if session.mode == "campaign":
		data.selection = "Campaign Menu"
		if won and int(campaign_result.get("error",FAILED)) == OK:
			if bool(campaign_result.get("first_clear",false)):
				for entry in [["credits","Credits","rank"],["xp","Experience","memory"],["skill_points","Skill points","sword"]]:
					if int(campaign_result.get(entry[0],0)) > 0: data.rewards.append({"label":entry[1],"value":"+%d" % campaign_result[entry[0]],"icon":entry[2]})
				var art := str(campaign_result.get("art",""))
				if not art.is_empty(): data.details.append("Combat Art learned: "+str(SkillCatalog.ARTS[art].name))
			data.progress = "Progress saved - Next stage unlocked" if session.stage_id < CampaignCatalog.STAGES.size() else "Progress saved - Campaign complete"
			if not bool(campaign_result.get("first_clear",false)): data.progress += " - First-clear rewards already collected"
			if int(campaign_result.get("memory_error",OK)) != OK: data.progress += " - Reflection unlock save pending"
		else: data.notice = "Owned supplies used during this attempt remain consumed."
		if results_retry_save.visible: data.notice = "Save incomplete. Retry saving before continuing."
	elif session.mode == "demo":
		data.selection = "Demo Selection"; data.retry_label = "Rematch"
		data.notice = "Presentation fight - no permanent rewards, records, unlocks or saved supplies affected."
	elif session.mode in ["reflection","gauntlet","challenge"]:
		data.selection = "Boss Selection"; data.retry_label = "Restart Trial" if session.mode == "gauntlet" else "Rematch"
		data.notice = "Practice encounter - No permanent rewards or owned supplies consumed."
		if session.mode == "challenge":
			data.notice = "Temporary supplies. Any challenge unlocks are shown in the saved result."
			data.progress = results_detail.text
		if session.mode == "gauntlet":
			data.details.append("Trial bosses defeated: %d of %d" % [session.trial_index+(1 if won else 0),session.trial_bosses.size()])
			data.details.append("Total trial duration: "+BattleResults.duration(session.trial_elapsed+fight_seconds))
	else: data.notice = "No progression rewards. Supply rules follow the selected mode."
	for item in session.match_used:
		if int(session.match_used[item]) > 0: data.details.append("%s used: %d" % [str(SkillCatalog.ITEMS.get(item,{}).get("name",item)),int(session.match_used[item])])
	var first := not results_started
	results_started = true
	# End-of-deathblow already resolved before this point. Leave its final pose intact.
	for actor in [player,enemy]: actor.set_physics_process(false)
	var hud := results_panel.get_parent()
	for child in hud.get_children():
		if child != results_panel and child is CanvasItem:
			if child is Control: child.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if first and not GamePreferences.current().data.reduced_motion: create_tween().tween_property(child,"modulate:a",0,.35)
			else: child.hide()
	results_panel.present(data,first)

func result_coaching(source: String) -> String:
	if source.contains("backstab"): return "Release held thrusts cautiously. After Father counters, watch his landing and follow-up."
	if source.contains("sweep"): return "Jump over the low sweep, then jump again above the enemy for a head stomp."
	if source.contains("thrust"): return "Time a neutral dash into the thrust for Mikiri, or deflect at contact."
	if source.contains("lightning"): return "Catch lightning while airborne, then attack before touching down."
	if source.contains("grab"): return "Leave the grab's reach; guarding cannot stop it."
	if source.contains("dragon") or source.contains("flash"): return "Read the first sword slash separately from the travelling shockwave."
	return "Watch the opponent's recovery, then use a measured attack or timed deflection."
