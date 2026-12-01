extends "res://scripts/main.gd"

var sandbox_panel: PanelContainer
var sandbox_layer: CanvasLayer
var sandbox_open := false
var repeat_clock := 2.0
var attack_choice: OptionButton
var attack_ids: Array[String] = []
var move_choice: OptionButton
var move_ids: Array[String] = []

func _ready() -> void:
	GameSession.current().mode = "sandbox"
	GameSession.current().arena_index = clampi(int(GameSession.current().sandbox_config.arena),0,4)
	super._ready()
	if encounter_mechanics != null:
		encounter_mechanics.queue_free(); encounter_mechanics = null
	build_sandbox_ui()
	reset_sandbox()
	set_sandbox_open(true)

func maybe_show_controls_tutorial() -> void: pass

func _input(event: InputEvent) -> void:
	if sandbox_open:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			set_sandbox_open(false); get_viewport().set_input_as_handled()
		return
	super._input(event)

func _unhandled_input(event: InputEvent) -> void:
	if sandbox_open: return
	super._unhandled_input(event)

func build_arena() -> void:
	super.build_arena()
	if arena_index == 2:
		var floor_ := arena.get_node_or_null("PearlStonePlatform")
		if floor_ != null:
			for mesh in floor_.find_children("*","MeshInstance3D",true,false):
				var stone := StandardMaterial3D.new(); stone.albedo_color = Color("#59656a"); stone.roughness = .95; mesh.material_override = stone
		var sun := arena.get_node_or_null("SingleMobileSun") as DirectionalLight3D
		if sun != null: sun.light_energy = .95
	# A clear sparring court inside the selected existing arena. Marked lanes
	# and range posts stay outside the central fighting space.
	for x in [-4,0,4]:
		arena.block("PracticeLane",Vector3(x,.035,0),Vector3(.035,.012,14),"#c2ad79")
	for distance in [2,4,6]:
		arena.block("RangeMark",Vector3(0,.04,-distance),Vector3(8,.012,.035),"#c2ad79")
		var label := Label3D.new(); label.text = str(distance)+" m"; label.font_size = 40; label.pixel_size = .006; label.position = Vector3(4.5,.15,-distance); label.rotation_degrees.x = -90; arena.add_child(label)
	for x in [-8,8]:
		for z in [-6,0,6]:
			arena.cylinder("TrainingPost",Vector3(x,.8,z),.17,1.6,"#786548",12)
			arena.cylinder("WrappedTarget",Vector3(x,1.05,z),.26,.7,"#b5a679",12)

func build_fighters() -> void:
	var config := GameSession.current().sandbox_config
	player = SandboxCatalog.create(config.player,true,self)
	player.name = "ControlledModel"
	enemy = SandboxCatalog.create(config.opponent,false,self)
	enemy.name = "PracticeOpponent"
	player.opponent = enemy; enemy.opponent = player
	player.damage_received.connect(func(amount): show_damage_notice(player,amount))
	enemy.damage_received.connect(func(amount): show_damage_notice(enemy,amount))
	player.struck.connect(_on_struck); enemy.struck.connect(_on_struck)
	player.item_feedback.connect(_on_item_feedback)
	player.staggered.connect(_on_staggered); enemy.staggered.connect(_on_staggered)
	player.eliminated.connect(_on_eliminated); enemy.eliminated.connect(_on_eliminated)
	enemy.attack_started.connect(_on_enemy_attack_started)

func configure_encounter() -> void:
	player.position = Vector3(0,.1,3); enemy.position = Vector3(0,.1,-1)
	player.visual.rotation.y = 0; enemy.visual.rotation.y = PI

func build_combat_panel(root: Control, fighter: Fighter, _title: String, opponent_panel: bool) -> void:
	var config := GameSession.current().sandbox_config
	var model := SandboxCatalog.entry(config.opponent if opponent_panel else config.player)
	super.build_combat_panel(root,fighter,str(model.name).to_upper(),opponent_panel)

func _process(delta: float) -> void:
	if sandbox_open: return
	super._process(delta)
	var config := GameSession.current().sandbox_config
	if config.unlimited:
		player.focus = 100; player.art_cooldowns.clear(); player.item_cooldown = 0
		for id in GameSession.current().temporary_allowances: GameSession.current().temporary_allowances[id] = 99
	if config.invulnerable: player.hp = player.health_cap()
	if config.behavior in ["slash","thrust","sweep"]:
		repeat_clock -= delta
		if repeat_clock <= 0 and enemy.attack_left <= 0 and enemy.stagger_left <= 0:
			repeat_clock = 3.0; enemy.start_attack({"slash":"light","thrust":"thrust","sweep":"sweep"}[config.behavior])
	elif config.behavior == "guard" and enemy.stagger_left <= 0: enemy.begin_guard()
	if player.position.y < -5 or enemy.position.y < -5: reset_sandbox()
	if game_over and not deathblow_active: reset_sandbox()

func reset_sandbox() -> void:
	release_combat_inputs()
	if deathblow_tween != null and deathblow_tween.is_valid(): deathblow_tween.kill()
	deathblow_active = false; deathblow_finished = false; posture_execution = false; game_over = false
	results_panel.hide()
	for actor in [player,enemy]:
		actor.combat_locked = false; actor.reset_for_practice(); actor.focus = 100
	player.training_invulnerable = bool(GameSession.current().sandbox_config.invulnerable)
	enemy.training_invulnerable = true
	var behavior: String = GameSession.current().sandbox_config.behavior
	enemy.ai_style = str(enemy.get_meta("sandbox_style","balanced")) if behavior == "ai" else "training"
	configure_encounter()
	GameSession.current().prepare_attempt()
	repeat_clock = 2.0
	update_camera(0)

func _on_eliminated(_victim: Fighter) -> void:
	call_deferred("reset_sandbox")

func switch_arena() -> void:
	GameSession.current().sandbox_config.arena = (arena_index+1)%5
	get_tree().reload_current_scene()

func add_choice(parent: Node, title: String, names: Array, selected: int, changed: Callable) -> OptionButton:
	var label := Label.new(); label.text = title; parent.add_child(label)
	var choice := OptionButton.new(); choice.custom_minimum_size.y = 46; choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL; choice.clip_text = true
	for text in names: choice.add_item(str(text))
	choice.select(maxi(0,selected)); choice.item_selected.connect(changed); parent.add_child(choice)
	return choice

func add_button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new(); button.text = text; button.custom_minimum_size.y = 46; button.pressed.connect(action); parent.add_child(button); return button

func build_sandbox_ui() -> void:
	sandbox_layer = CanvasLayer.new(); sandbox_layer.layer = 30; add_child(sandbox_layer)
	var root := Control.new(); sandbox_layer.add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tools := Button.new(); tools.name = "TrainingTools"; tools.text = "TRAINING TOOLS"; tools.set_anchors_preset(Control.PRESET_CENTER_TOP); tools.offset_left = -100; tools.offset_right = 100; tools.offset_top = 72; tools.offset_bottom = 118; tools.pressed.connect(func(): set_sandbox_open(not sandbox_open)); root.add_child(tools)
	sandbox_panel = PanelContainer.new(); sandbox_panel.name = "TrainingPanel"; sandbox_panel.theme = UITheme.dialog(); root.add_child(sandbox_panel)
	var panel_style := StyleBoxFlat.new(); panel_style.bg_color = Color("#142028"); panel_style.border_color = Color("#ab956c"); panel_style.set_border_width_all(1); panel_style.set_content_margin_all(18); sandbox_panel.add_theme_stylebox_override("panel",panel_style)
	sandbox_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); sandbox_panel.offset_left = 30; sandbox_panel.offset_top = 26; sandbox_panel.offset_right = -30; sandbox_panel.offset_bottom = -26
	var scroll := MenuScroll.new(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sandbox_panel.add_child(scroll)
	var column := VBoxContainer.new(); column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.add_theme_constant_override("separation",10); scroll.add_child(column)
	var title := Label.new(); title.text = "TRAINING / FREE MODE"; title.add_theme_font_size_override("font_size",26); column.add_child(title)
	var info := Label.new(); info.text = "All available models and Arts are temporary here. No rewards, unlocks or inventory changes."; info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; column.add_child(info)
	add_button(column,"Resume training",func(): set_sandbox_open(false))
	var config := GameSession.current().sandbox_config
	var entries := SandboxCatalog.entries(); var names := []; var ids := []
	for data in entries: names.append(data.name); ids.append(data.id)
	add_choice(column,"Controlled model",names,ids.find(config.player),func(index): config.player = ids[index])
	add_choice(column,"Opponent model",names,ids.find(config.opponent),func(index): config.opponent = ids[index])
	var behavior_ids := ["idle","guard","slash","thrust","sweep","ai"]
	add_choice(column,"Opponent behavior",["Idle target","Hold guard","Repeat slash","Repeat thrust","Repeat sweep","Fight with model AI"],behavior_ids.find(config.behavior),func(index): config.behavior = behavior_ids[index])
	add_choice(column,"Environment",["Ember Rooftop","Reed Field","Training Court","Ravine Bridge","Monastery"],int(config.arena),func(index): config.arena = index)
	for key in ["unlimited","invulnerable"]:
		var toggle := CheckButton.new(); toggle.text = "Unlimited focus / supplies / no cooldowns" if key == "unlimited" else "Player cannot die"; toggle.clip_text = true; toggle.button_pressed = bool(config[key]); column.add_child(toggle)
		toggle.toggled.connect(func(enabled): config[key] = enabled)
	for slot in range(3):
		var art_ids := SkillCatalog.ARTS.keys(); var art_names := []
		for id in art_ids: art_names.append(SkillCatalog.ARTS[id].name)
		add_choice(column,"Combat Art "+str(slot+1),art_names,art_ids.find(config.arts[slot]),func(index): config.arts[slot] = art_ids[index])
	for slot in range(2):
		var item_ids := SkillCatalog.ITEMS.keys(); var item_names := []
		for id in item_ids: item_names.append(SkillCatalog.ITEMS[id].name)
		add_choice(column,"Item "+str(slot+1),item_names,item_ids.find(config.items[slot]),func(index): config.items[slot] = item_ids[index])
	add_button(column,"Apply setup and restart training",func(): get_tree().reload_current_scene())
	add_button(column,"Reset positions and refill",func(): reset_sandbox(); set_sandbox_open(false))
	add_button(column,"Swap control with opponent",func(): var previous: String = config.player; config.player = config.opponent; config.opponent = previous; get_tree().reload_current_scene())
	add_choice(column,"Weapon preview",["Katana","Spear","Hammer","Bow"],0,func(index):
		if player.weapon_controller != null: player.weapon_controller.select_weapon(["sword","spear","hammer","bow"][index]))
	add_choice(column,"Guard stance preview",["Automatic","Right side / blade up-left","Left side / blade up-right"],0,func(index): player.base_character.pose_driver.guard_side_override = [0.0,1.0,-1.0][index])
	for kind in ["light","heavy","thrust","sweep","spin","grab"]: attack_ids.append(kind)
	attack_choice = add_choice(column,"Controlled attack",attack_ids,0,func(_index): pass)
	add_button(column,"Execute selected attack",func(): set_sandbox_open(false); player.clear_actions(); player.start_attack(attack_ids[attack_choice.selected]))
	var move_names := []
	var style: String = player.get_meta("named_move_style",player.get_meta("sandbox_style",player.ai_style))
	for id in BossMoveCatalog.MOVES:
		if BossMoveCatalog.MOVES[id].style == style: move_ids.append(id); move_names.append(BossMoveCatalog.MOVES[id].name)
	if not move_ids.is_empty():
		move_choice = add_choice(column,"Model's named move",move_names,0,func(_index): pass)
		add_button(column,"Execute named move (current phase / range rules)",run_named_move)
	add_choice(column,"Controlled boss phase",["Phase 1","Phase 2 / one heart"],0,func(index): player.hearts = 3 if index == 0 else 1)
	add_button(column,"Stagger target / test deathblow",func(): set_sandbox_open(false); enemy.begin_stagger())
	add_button(column,"Reduce player health / test healing",func(): player.hp = player.health_cap()*.45; config.invulnerable = false; set_sandbox_open(false))
	add_button(column,"Main menu",func(): GameSession.current().open_menu())

func run_named_move() -> void:
	set_sandbox_open(false)
	var id := move_ids[move_choice.selected]
	player.ai_attack_step += 1; player.move_sequence.special_ticket = player.ai_attack_step
	if not player.move_sequence.begin(id): _on_item_feedback("MOVE NOT READY / CHECK PHASE, RANGE OR COOLDOWN")

func set_sandbox_open(enabled: bool) -> void:
	sandbox_open = enabled; sandbox_panel.visible = enabled
	release_combat_inputs()
	# Freeze actors without pausing the tool UI or mutating global time scale.
	for actor in [player,enemy]:
		actor.process_mode = Node.PROCESS_MODE_DISABLED if enabled else Node.PROCESS_MODE_INHERIT
		actor.set_physics_process(not enabled)
		actor.anim_player.speed_scale = 0 if enabled else 1
	if not enabled: update_skill_controls()
