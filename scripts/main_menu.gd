extends Node3D

const TITLE_FONT = preload("res://assets/fonts/Cinzel.ttf")
const GOLD := Color("#cbb78a")
const IVORY := Color("#ede6d5")
var hero: Fighter
var camera: Camera3D
var menu_column: VBoxContainer
var menu_scroll: MenuScroll
var menu_divider: ColorRect
var menu_footer: Label
var brand_controls: Array[Control] = []
var detail: Label
var breadcrumb: Label
var page := "main"
var elapsed := 0.0
var page_tween: Tween
var profile_status: ProfileStatus
var showcase_caption: Label
var showcase_enemy := false
var showcase_camera_origin := Vector3(0.20, 2.45, 3.9)
var showcase_focus := Vector3(0.20, 1.85, 0)
var showcase_fov := 34.0
var showcase_torso_y := 0.30
# -1: idle, -2: mouse, nonnegative: the owning touch index.
var showcase_pointer := -1
var selected_stage_id := 0
var pending_stage_id := 0
var stage_confirmation: ConfirmationDialog
var settings_panel: SettingsPanel
var store_category := "items"
var store_quantity := 1
var character_purchase: ConfirmationDialog
var store_entries: VBoxContainer

func _ready() -> void:
	if NetworkManager.current().cli_server:
		set_process(false)
		queue_free()
		return
	ThemeAudio.current().set_context("menu")
	CombatAudio.stop_effects()
	GameSession.current().mode = "menu"
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	build_stage()
	build_ui()
	show_main()
	for hud in [menu_scroll, profile_status, detail, breadcrumb, showcase_caption]: hud.set_meta("safe_hud", true)
	GamePreferences.current().changed.connect(apply_safe_hud)
	PlayerProgress.current().changed.connect(refresh_player_model)
	get_viewport().size_changed.connect(apply_safe_hud)
	apply_safe_hud.call_deferred()

func stage_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.94
	return material

func stage_box(point: Vector3, size_: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size_
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = point
	node.material_override = material
	add_child(node)
	return node

func build_stage() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0b1317")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#738f9c")
	environment.ambient_light_energy = 0.55
	CharacterSurfaceQuality.light_reflections(environment)
	world.environment = environment
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, -28, 0)
	key.light_color = Color("#d7d7ca")
	key.light_energy = 1.45
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 9.0
	add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(2.4, 3.8, -2)
	rim.light_color = Color("#8ab7d2")
	rim.light_energy = 3.0
	rim.omni_range = 8
	add_child(rim)
	stage_box(Vector3(0, -0.15, -1), Vector3(30, 0.2, 24), stage_material(Color("#172328")))
	var rock_material := stage_material(Color("#0c1b20"))
	for i in range(8):
		var rock := stage_box(Vector3(-6.5 + i * 2.0, 1.8, -4.5 - float(i % 3)), Vector3(2.4, 4.5 + float(i % 3), 2.8), rock_material)
		rock.rotation_degrees = Vector3(0, i * 17, -14 + i * 5)
	var reed_material := stage_material(Color("#526668"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 719
	for i in range(80):
		var x := rng.randf_range(-5, 6)
		var z := rng.randf_range(-3.8, 2.0)
		if Vector2(x - 1.4, z).length() < 1.2: continue
		var height := rng.randf_range(0.25, 0.85)
		var reed := stage_box(Vector3(x, height * 0.5, z), Vector3(0.028, height, 0.025), reed_material)
		reed.rotation_degrees.z = rng.randf_range(-24, 24)
		reed.rotation_degrees.y = rng.randf_range(0, 180)
	create_showcase({})
	camera = Camera3D.new()
	camera.name = "MenuCamera"
	camera.position = showcase_camera_origin
	camera.fov = showcase_fov
	camera.current = true
	add_child(camera)
	camera.look_at(showcase_focus)
	var portrait_fill := OmniLight3D.new()
	portrait_fill.name = "PortraitFill"
	portrait_fill.position = Vector3(0.4, 2.7, 2.2)
	portrait_fill.light_color = Color("#c0d3da")
	portrait_fill.light_energy = 0.85
	portrait_fill.omni_range = 5
	add_child(portrait_fill)
	var embers := CPUParticles3D.new()
	embers.name = "MenuEmbers"
	embers.amount = 36
	embers.lifetime = 5.0
	embers.position = Vector3(1.2, 2.0, 0.4)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(3.5, 1.6, 1.0)
	embers.direction = Vector3.UP
	embers.spread = 18
	embers.gravity = Vector3.ZERO
	embers.initial_velocity_min = 0.04
	embers.initial_velocity_max = 0.14
	embers.color = Color("#f79b48")
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	quad.material = CombatEffects.particle_material(CombatEffects.FLASH)
	embers.mesh = quad
	add_child(embers)

func create_showcase(entry: Dictionary) -> void:
	showcase_pointer = -1
	if is_instance_valid(hero):
		remove_child(hero)
		hero.queue_free()
	showcase_enemy = not entry.is_empty()
	hero = Fighter.new()
	hero.name = "EnemyShowcase" if showcase_enemy else "MenuPlayer"
	hero.is_player = not showcase_enemy
	hero.ai_style = str(entry.get("style", "balanced"))
	if hero.ai_style in ["shinobi", "illusion"]: hero.character_variant = "female"
	hero.position = Vector3(1.08, 0, 0)
	hero.rotation_degrees.y = 146 if showcase_enemy else 38
	add_child(hero)
	hero.set_physics_process(false)
	hero.combat_locked = true
	hero.anim_player.stop()
	if showcase_enemy: EnemyAppearance.configure(hero, hero.ai_style)
	var torso := hero.visual.get_node("UpperBody") as Node3D
	showcase_torso_y = -0.12 if showcase_enemy else 0.22
	torso.rotation = Vector3(0.08, showcase_torso_y, -0.06)
	hero.base_character.pose_driver.portrait_head_turn = 0.15 if showcase_enemy else 0.72
	hero.base_character.pose_driver.portrait_head_pitch = 0.0 if showcase_enemy else -0.24
	if showcase_enemy:
		hero.guarding = false
		torso.get_node("RightArm").rotation = Vector3(-0.18, 0.15, -0.10)
		hero.sword_pivot.position = Vector3(0.01, -0.22, -0.05)
		hero.sword_pivot.global_rotation = Vector3(-0.10, -0.1, deg_to_rad(150))
	else:
		torso.get_node("RightArm").rotation = Vector3(-2.35, 0.12, -0.42)
		torso.get_node("LeftArm").rotation = Vector3(0.16, 0.18, 0.18)
		hero.sword_pivot.position = Vector3(0, -0.56, -0.025)
		hero.sword_pivot.global_rotation = Vector3(0.06, -0.18, deg_to_rad(114))
		hero.sword_pivot.global_position = hero.visual.to_global(Vector3(0.56, 2.25, 0.10))
		hero.base_character.pose_driver.portrait_raised_elbow = true
	showcase_camera_origin = Vector3(0.20, 2.45, 3.9)
	showcase_focus = Vector3(0.20, 1.85, 0)
	showcase_fov = 34
	if not showcase_enemy:
		showcase_camera_origin = Vector3(0.20, 2.58, 3.72)
		showcase_focus = Vector3(0.20, 1.94, 0)
		showcase_fov = 33
	if hero.ai_style == "colossus":
		showcase_camera_origin = Vector3(0.20, 3.1, 4.9)
		showcase_focus = Vector3(0.20, 2.3, 0)
		showcase_fov = 38
	elif hero.ai_style == "dragon":
		showcase_camera_origin = Vector3(0.20, 2.6, 5.5)
		showcase_focus = Vector3(0.20, 1.3, 0)
		showcase_fov = 42
	elif hero.ai_style in ["hound", "rooster"]:
		showcase_camera_origin = Vector3(0.20, 1.45, 3.8)
		showcase_focus = Vector3(0.20, 0.72, 0)
		showcase_fov = 36
	if is_instance_valid(camera): camera.fov = showcase_fov
	if is_instance_valid(showcase_caption): showcase_caption.text = str(entry.enemy).to_upper() if showcase_enemy else "T H E   W A Y   O F   T H E   S W O R D"

func preview_stage(id: int) -> void:
	if not PlayerProgress.current().stage_unlocked(id): return
	var entry := CampaignCatalog.stage(id)
	if entry.is_empty(): return
	selected_stage_id = id
	begin_page("stage_preview", "Stage %d / %s" % [id, entry.title])
	create_showcase(entry)
	paragraph(str(entry.goal))
	paragraph("Opponent: " + str(entry.enemy))
	paragraph("Replay / no additional first-clear rewards" if PlayerProgress.current().data.cleared_stages.has(id) else "First-clear reward: %d-%d credits / 1-3 skill points" % [roundi(entry.credits * 0.8), roundi(entry.credits * 1.2)])
	menu_button("Start Match", request_stage_confirmation, "Begin this stage.")
	menu_button("Back", show_campaign)
	focus_first()
	request_stage_confirmation()

func request_stage_confirmation() -> void:
	var entry := CampaignCatalog.stage(selected_stage_id)
	if entry.is_empty() or not PlayerProgress.current().stage_unlocked(selected_stage_id): return
	pending_stage_id = selected_stage_id
	stage_confirmation.title = "Begin Stage %d?" % selected_stage_id
	stage_confirmation.dialog_text = "%s\nOpponent: %s\n\n%s\n\nReady to enter this match?" % [entry.title, entry.enemy, entry.goal]
	stage_confirmation.popup_centered(Vector2i(460, 240))

func confirm_stage_start() -> void:
	var id := pending_stage_id
	pending_stage_id = 0
	stage_confirmation.hide()
	if id > 0 and GameSession.current().start_campaign_stage(id) != OK: detail.text = "This stage could not be started."

func text_label(parent: Node, text: String, font_size: int, color: Color = IVORY) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", maxi(16,font_size))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = Theme.new()
	root.theme.default_font_size = 20
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.46, 0.72, 1.0])
	gradient.colors = PackedColorArray([Color(0.025, 0.035, 0.04, 0.99), Color(0.025, 0.035, 0.04, 0.97), Color(0.025, 0.035, 0.04, 0.25), Color(0.025, 0.035, 0.04, 0.02)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2.ZERO
	texture.fill_to = Vector2.RIGHT
	var shade := TextureRect.new()
	shade.texture = texture
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fade the lower portrait into the menu instead of exposing the base outfit.
	var lower_gradient := Gradient.new()
	lower_gradient.colors = PackedColorArray([Color(0.025, 0.035, 0.04, 0), Color(0.025, 0.035, 0.04, 1)])
	var lower_texture := GradientTexture2D.new()
	lower_texture.gradient = lower_gradient
	lower_texture.fill_from = Vector2(0, 0.25)
	lower_texture.fill_to = Vector2(0, 0.85)
	var portrait_fade := TextureRect.new()
	portrait_fade.name = "PortraitFade"
	portrait_fade.texture = lower_texture
	portrait_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(portrait_fade)
	portrait_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait_fade.anchor_left = 0.43
	var portrait_frame := preload("res://scripts/menu_portrait_frame.gd").new()
	portrait_frame.name = "PortraitFrame"
	root.add_child(portrait_frame)
	portrait_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var portrait_title := text_label(root, "T H E   W A Y   O F   T H E   S W O R D", 16, GOLD)
	portrait_title.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	portrait_title.offset_left = -530
	portrait_title.offset_top = -72
	portrait_title.offset_right = -65
	portrait_title.offset_bottom = -48
	portrait_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	showcase_caption = portrait_title
	var rotate_hint := text_label(root, "DRAG TO ROTATE", 16, Color("#b4c0c3"))
	rotate_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rotate_hint.offset_left = -530
	rotate_hint.offset_top = -42
	rotate_hint.offset_right = -65
	rotate_hint.offset_bottom = -18
	rotate_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var eyebrow := text_label(root, "S W O R D   /   P O S T U R E   /   R E S O L V E", 14, GOLD)
	eyebrow.position = Vector2(78, 48)
	var blade_mark := TextureRect.new()
	blade_mark.texture = preload("res://assets/ui/mortal_blade_mark.svg")
	blade_mark.position = Vector2(66, 66)
	blade_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blade_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	blade_mark.size = Vector2(430, 133)
	blade_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(blade_mark)
	var title := text_label(root, "MORTAL BLADE", 48)
	title.add_theme_font_override("font", TITLE_FONT)
	title.position = Vector2(72, 98)
	var subtitle := text_label(root, "T H E   L A S T   O A T H", 18, GOLD)
	subtitle.add_theme_font_override("font", TITLE_FONT)
	subtitle.position = Vector2(79, 165)
	var divider := ColorRect.new()
	menu_divider = divider
	divider.color = Color(0.79, 0.68, 0.45, 0.45)
	divider.position = Vector2(80, 210)
	divider.size = Vector2(402, 1)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(divider)
	breadcrumb = text_label(root, "", 14, Color("#bbc5c6"))
	breadcrumb.position = Vector2(80, 217)
	menu_scroll = MenuScroll.new()
	menu_scroll.name = "MainMenuScroll"
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(menu_scroll)
	menu_column = VBoxContainer.new()
	menu_column.name = "MenuChoices"
	menu_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_column.add_theme_constant_override("separation", 6)
	menu_scroll.add_child(menu_column)
	detail = text_label(root, "", 16, Color("#c6d0d0"))
	detail.position = Vector2(94, 620)
	detail.size = Vector2(420, 45)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.max_lines_visible = 2
	var footer := text_label(root, "ARROWS / ENTER   SELECT     ESC   BACK", 14, Color("#b4c0c3"))
	menu_footer = footer
	footer.position = Vector2(80, 686)
	profile_status = ProfileStatus.new()
	root.add_child(profile_status)
	profile_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	profile_status.offset_left = -324
	profile_status.offset_right = -24
	profile_status.offset_top = 18
	profile_status.offset_bottom = 118
	brand_controls = [eyebrow,blade_mark,title,subtitle]
	layout_menu()
	stage_confirmation = ConfirmationDialog.new()
	stage_confirmation.theme = UITheme.dialog()
	stage_confirmation.ok_button_text = "Start Match"
	stage_confirmation.cancel_button_text = "Cancel"
	stage_confirmation.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_confirmation.get_label().custom_minimum_size.x = 420
	add_child(stage_confirmation)
	stage_confirmation.confirmed.connect(confirm_stage_start)
	stage_confirmation.canceled.connect(func(): pending_stage_id = 0)


func button_style(hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.58, 0.48, 0.28, 0.12) if hovered else Color(0, 0, 0, 0)
	style.border_color = Color("#bd7456") if hovered else Color(0.6, 0.5, 0.3, 0.2)
	style.border_width_left = 3 if hovered else 1
	style.content_margin_left = 16
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style

func menu_button(title: String, action: Callable, hint := "", parent: Node = null, compact := false) -> Button:
	var button := Button.new()
	button.text = title
	button.icon = UIIcons.for_label(title)
	button.expand_icon = true
	var painted := UIIcons.is_painted(button.icon)
	button.add_theme_constant_override("icon_max_width", 48 if painted else 22)
	button.add_theme_constant_override("h_separation", 14)
	button.clip_text = true
	button.tooltip_text = title + "\n" + hint
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 60 if painted else (46 if compact else 48))
	button.add_theme_font_size_override("font_size", 20 if compact else 28)
	button.add_theme_color_override("font_color", IVORY)
	button.add_theme_color_override("font_hover_color", Color("#ffe1a8"))
	button.add_theme_color_override("font_focus_color", Color("#ffe1a8"))
	button.add_theme_color_override("font_disabled_color", Color("#9aa5a7"))
	button.add_theme_stylebox_override("normal", button_style(false))
	button.add_theme_stylebox_override("hover", button_style(true))
	button.add_theme_stylebox_override("focus", button_style(true))
	button.add_theme_stylebox_override("pressed", button_style(true))
	button.add_theme_stylebox_override("disabled", button_style(false))
	button.pressed.connect(action)
	button.mouse_entered.connect(func(): detail.text = hint)
	button.focus_entered.connect(func(): detail.text = hint)
	(menu_column if parent == null else parent).add_child(button)
	return button

func begin_page(id: String, heading: String) -> void:
	showcase_pointer = -1
	if page == "lan" and id != "lan": NetworkManager.current().leave()
	if page == "online_private" and id != "online_private": OnlineSessionController.current().leave_room()
	page = id
	if id != "stage_preview" and showcase_enemy: create_showcase({})
	profile_status.visible = id != "options"
	profile_status.rank_context = id == "online_ranked"
	var trail: String = {"main": "", "single_player": "SINGLE PLAYER", "campaign": "SINGLE PLAYER  /  CAMPAIGN", "supplies": "CAMPAIGN  /  SUPPLIES", "equipment": "SUPPLIES  /  EQUIPMENT", "offline_duels": "SINGLE PLAYER  /  DUELS", "multiplayer": "MULTIPLAYER", "reflections": "REFLECTION OF STRENGTH", "trials": "REFLECTIONS  /  TRIALS", "records": "TRIALS  /  RECORDS", "stage_preview": "CAMPAIGN  /  STAGE PREVIEW", "options": "OPTIONS"}.get(id, "MULTIPLAYER")
	if id == "store": trail = "STORE"
	breadcrumb.text = "HOME  /  " + trail if not trail.is_empty() else ""
	if page_tween != null and page_tween.is_valid(): page_tween.kill()
	for child in menu_column.get_children():
		menu_column.remove_child(child)
		child.queue_free()
	detail.text = ""
	menu_scroll.scroll_vertical = 0
	var label := text_label(menu_column, heading.to_upper(), 16, GOLD)
	label.custom_minimum_size.y = 26
	menu_column.modulate.a = 0
	page_tween = create_tween()
	page_tween.tween_property(menu_column, "modulate:a", 1.0, 0.16)
	# Reflow after the caller has added all page entries. Reflowing here
	# caches the heading-only content height in the scroll container.
	layout_menu.call_deferred()

func focus_first() -> void:
	for child in menu_column.find_children("*", "Button", true, false):
		if child is Button and not child.disabled:
			child.grab_focus()
			return

func paragraph(text: String) -> Label:
	var label := text_label(menu_column, text, 20, Color("#d1d9d7"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func show_main() -> void:
	begin_page("main", "Main Menu")
	menu_button("Single Player", show_single_player, "Offline sword combat. Choose your battleground.")
	menu_button("Multiplayer", show_multiplayer, "Practice PvP, Classic, and Ranked.")
	menu_button("Store",show_store,"Spend earned credits on supplies, Combat Arts and cosmetic characters.")
	menu_button("Reflection Of Strength", show_reflections, "Revisit defeated bosses. Free attempts, no rewards.")
	menu_button("Options", show_options, "Game settings.")
	if GameSession.dev_mode_available():
		menu_button("Dev Mode", show_dev_mode, "Test any boss directly. Editor or dedicated boss-test APK only.")
	menu_button("Quit", func(): get_tree().quit(), "Close the game.")
	focus_first()

func show_single_player() -> void:
	begin_page("single_player", "Single Player")
	if not GameSession.current().read_checkpoint().is_empty():
		menu_button("Resume saved run", func(): GameSession.current().resume_checkpoint(), "Resume from the last wave or boss checkpoint.")
	menu_button("Campaign", show_campaign, "Clear stages, earn first-clear rewards, and unlock boss memories.")
	menu_button("Guided Training", func(): GameSession.current().start_tutorial(), "Practice each core mechanic with free temporary supplies.")
	if GameSession.dev_mode_available():
		menu_button("Training / Free Mode", func(): GameSession.current().start_sandbox(), "Control player and enemy models; test Arts, moves and items without saving.")
	menu_button("Optional Challenges", show_optional, "Permanent offline bosses, unlocked after Stage 6.")
	menu_button("Focused Practice", show_move_practice, "Repeat a chosen enemy move with free supplies.")
	menu_button("Offline Duels", show_offline_duels, "Choose from five battlegrounds.")
	menu_button("Back", show_main)
	focus_first()

func show_offline_duels() -> void:
	begin_page("offline_duels", "Offline Duels")
	paragraph("OFFLINE DUEL / Choose a battleground.")
	for i in range(5):
		var index := i
		menu_button(["Ember Rooftop", "Windswept Reed Field", "Celestial Court", "Ravine Bridge", "Echo Monastery"][i], func(): GameSession.current().start_duel(index), "Fight an offline opponent in this arena.", null, true)
	menu_button("Back", show_single_player, "", null, true)
	focus_first()

func show_campaign() -> void:
	begin_page("campaign", "Campaign / Nine Chapters")
	var progress := PlayerProgress.current()
	var next_id := progress.next_stage()
	menu_button("Continue / Stage %d" % next_id, func(): preview_stage(next_id), "Resume at your next unlocked encounter.", null, true)
	var scroll := MenuScroll.new()
	scroll.custom_minimum_size = Vector2(440, 150)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for entry in CampaignCatalog.STAGES:
		var id: int = entry.id
		var unlocked := progress.stage_unlocked(id)
		var suffix := " / CLEARED" if progress.data.cleared_stages.has(id) else ("" if unlocked else " / LOCKED")
		var button := menu_button("%d. %s%s" % [id, entry.title, suffix], func(): preview_stage(id), entry.goal, list, true)
		button.disabled = not unlocked
	menu_button("Supplies / Combat Arts / Loadout", show_supplies, "Items, special skills, equipment and stat upgrades.", null, true)
	menu_button("Back", show_single_player, "", null, true)
	focus_first()

func show_supplies() -> void:
	begin_page("supplies", "Supplies")
	var progress := PlayerProgress.current()
	var list := equipment_list()
	for id in SkillCatalog.ITEMS:
		var item: Dictionary = SkillCatalog.ITEMS[id]
		var buy := menu_button("%s / %d credits / owned %d" % [item.name, item.price, progress.item_count(id)], func(): shop_item(id), item.description, list, true)
		buy.disabled = progress.data.credits < item.price or progress.load_error != OK
	for id in SkillCatalog.ARTS:
		var art: Dictionary = SkillCatalog.ARTS[id]
		var owned: bool = progress.data.owned_arts.has(id)
		var buy := menu_button(str(art.name) + (" / OWNED" if owned else " / %d credits" % art.price), func(): shop_art(id), "%s  /  %d Focus / %ds cooldown" % [art.description, art.focus, art.cooldown], list, true)
		buy.disabled = owned or progress.data.credits < art.price or progress.load_error != OK
	menu_button("Equipment / Training", show_equipment, "Three Art slots, two item slots, saved sets and stat upgrades.", null, true)
	menu_button("Store / Characters",func(): show_store("characters"),"Unlock and select player appearances.",null,true)
	menu_button("Back", show_campaign, "", null, true)
	focus_first()

func refresh_player_model() -> void:
	if not is_inside_tree() or showcase_enemy or not is_instance_valid(hero): return
	if hero.base_character_model != GameSession.current().base_character_choice: create_showcase({})

func show_store(category := "") -> void:
	if category in ["items","arts","characters"]: store_category = category
	begin_page("store","Store / "+str({"items":"Supplies","arts":"Combat Arts","characters":"Characters"}[store_category]))
	var progress := PlayerProgress.current()
	if store_category != "items": paragraph("%d credits available" % int(progress.data.credits))
	else:
		var balance_row := HBoxContainer.new()
		menu_column.add_child(balance_row)
		text_label(balance_row,"%d credits / Quantity" % int(progress.data.credits),16)
		var quantity := SpinBox.new()
		quantity.name = "StoreQuantity"
		quantity.min_value = 1
		quantity.max_value = 99
		quantity.value = store_quantity
		quantity.custom_minimum_size = Vector2(150,44)
		balance_row.add_child(quantity)
		quantity.value_changed.connect(func(value): store_quantity = int(value); refresh_store_totals())
	var tabs := HBoxContainer.new()
	menu_column.add_child(tabs)
	var group := ButtonGroup.new()
	for id in ["items","arts","characters"]:
		var title: String = {"items":"Items","arts":"Arts","characters":"Characters"}[id]
		var tab := menu_button(title,func():
			if store_category != id: show_store(id)
		,"",tabs,true)
		tab.custom_minimum_size = Vector2(140,44)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.button_group = group
		tab.set_pressed_no_signal(store_category == id)
		var neutral := button_style(false)
		neutral.border_width_left = 0
		var selected := button_style(false)
		selected.bg_color = Color(0.58,0.48,0.28,0.22)
		selected.border_width_left = 0
		selected.border_width_bottom = 3
		selected.border_color = GOLD
		var focus := StyleBoxFlat.new()
		focus.bg_color = Color.TRANSPARENT
		focus.border_color = Color(1,1,1,.4)
		focus.set_border_width_all(1)
		tab.add_theme_stylebox_override("normal",neutral)
		tab.add_theme_stylebox_override("hover",neutral)
		tab.add_theme_stylebox_override("focus",focus)
		tab.add_theme_stylebox_override("pressed",selected)
		tab.add_theme_stylebox_override("hover_pressed",selected)
		tab.add_theme_color_override("font_pressed_color",Color("#ffe1a8"))
		tab.add_theme_color_override("font_hover_pressed_color",Color("#ffe1a8"))
	var list := equipment_list(150 if store_category == "items" else 180)
	list.name = "StoreEntries"
	store_entries = list
	if store_category == "items":
		for id in SkillCatalog.ITEMS:
			var entry: Dictionary = SkillCatalog.ITEMS[id]
			var total: int = entry.price*store_quantity
			var buy := menu_button("%s ×%d / %d credits / owned %d" % [entry.name,store_quantity,total,progress.item_count(id)],func(): buy_store_item(id),entry.description,list,true)
			buy.set_meta("store_id",id)
			buy.disabled = progress.load_error != OK or progress.data.credits < total
	elif store_category == "arts":
		for id in SkillCatalog.ARTS:
			var entry: Dictionary = SkillCatalog.ARTS[id]
			var owned: bool = progress.data.owned_arts.has(id)
			var buy := menu_button(str(entry.name)+(" / OWNED" if owned else " / %d credits" % entry.price),func(): buy_store_art(id),entry.description,list,true)
			buy.set_meta("store_id",id)
			buy.disabled = owned or progress.load_error != OK or progress.data.credits < entry.price
	else:
		for id in StoreCatalog.CHARACTERS:
			var entry: Dictionary = StoreCatalog.CHARACTERS[id]
			var owned: bool = progress.owns_character(id)
			var equipped: bool = progress.selected_character() == id
			var caption := str(entry.name)+(" / EQUIPPED" if equipped else (" / EQUIP" if owned else " / %d credits" % entry.price))
			var buy := menu_button(caption,func(): choose_store_character(id),entry.description,list,true)
			buy.set_meta("store_id",id)
			buy.disabled = equipped or progress.load_error != OK or (not owned and progress.data.credits < entry.price)
	menu_button("Equipment / Training",show_equipment,"Equip supplies and Combat Arts.",null,true)
	menu_button("Back",show_main,"",null,true)
	focus_first()

func refresh_store_totals() -> void:
	if page != "store" or store_category != "items" or not is_instance_valid(store_entries): return
	var progress := PlayerProgress.current()
	for buy in store_entries.get_children():
		if not buy is Button or not buy.has_meta("store_id"): continue
		var id: String = buy.get_meta("store_id")
		var entry: Dictionary = SkillCatalog.ITEMS[id]
		var total: int = entry.price*store_quantity
		buy.text = "%s ×%d / %d credits / owned %d" % [entry.name,store_quantity,total,progress.item_count(id)]
		buy.disabled = progress.load_error != OK or progress.data.credits < total

func store_error(error: Error) -> String:
	if error == ERR_UNAVAILABLE: return "Not enough credits."
	if error == ERR_ALREADY_EXISTS: return "Already owned. Nothing was charged."
	return "The purchase could not be saved. Nothing was charged."

func buy_store_item(id: String) -> void:
	var error := PlayerProgress.current().purchase_item(id,store_quantity)
	show_store()
	detail.text = "Supplies added to your inventory." if error == OK else store_error(error)

func buy_store_art(id: String) -> void:
	var error := PlayerProgress.current().purchase_art(id)
	show_store()
	detail.text = "Combat Art learned. Equip it in Equipment / Training." if error == OK else store_error(error)

func choose_store_character(id: String) -> void:
	var progress := PlayerProgress.current()
	if progress.owns_character(id):
		var error := progress.equip_character(id)
		show_store("characters")
		detail.text = "Character equipped. Applies to your next match." if error == OK else "Character selection could not be saved."
		return
	if character_purchase != null and is_instance_valid(character_purchase): character_purchase.queue_free()
	character_purchase = ConfirmationDialog.new()
	character_purchase.title = "Unlock character"
	character_purchase.dialog_text = "Unlock and equip %s for %d credits?\nAppearance only; no stat advantage." % [StoreCatalog.CHARACTERS[id].name,StoreCatalog.CHARACTERS[id].price]
	character_purchase.confirmed.connect(func():
		var error := progress.purchase_character(id)
		show_store("characters")
		detail.text = "Character unlocked and equipped." if error == OK else store_error(error))
	add_child(character_purchase)
	character_purchase.popup_centered(Vector2i(440,180))

func equipment_list(height := 180) -> VBoxContainer:
	var scroll := MenuScroll.new()
	scroll.custom_minimum_size = Vector2(450, height)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list

func shop_item(id: String) -> void:
	var error := PlayerProgress.current().purchase_item(id)
	show_supplies()
	detail.text = "Item added to inventory." if error == OK else "Purchase could not be saved. Nothing was charged."

func shop_art(id: String) -> void:
	var error := PlayerProgress.current().purchase_art(id)
	show_supplies()
	detail.text = "Combat Art learned. Equip it in Equipment / Training." if error == OK else "Purchase failed. Nothing was charged."

func show_equipment() -> void:
	begin_page("equipment", "Equipment / Training")
	var progress := PlayerProgress.current()
	var list := equipment_list()
	for arts in [true, false]:
		var ids: Array = [""]
		ids.append_array(progress.data.owned_arts if arts else SkillCatalog.ITEMS.keys())
		var equipped: Array = progress.data.art_slots if arts else progress.data.item_slots
		for slot in range(equipped.size()):
			var row := HBoxContainer.new()
			list.add_child(row)
			text_label(row, ("ART %d" if arts else "ITEM %d") % (slot + 1), 15)
			var select := OptionButton.new()
			select.custom_minimum_size = Vector2(300, 48)
			select.expand_icon = true
			select.add_theme_constant_override("icon_max_width", 36)
			select.get_popup().add_theme_constant_override("icon_max_width", 36)
			row.add_child(select)
			for id in ids:
				select.add_icon_item(UIIcons.get_icon("bag" if id == "" else id), "Empty" if id == "" else str((SkillCatalog.ARTS if arts else SkillCatalog.ITEMS)[id].name))
			select.select(ids.find(equipped[slot]))
			select.item_selected.connect(func(index: int):
				var error := progress.equip(arts, slot, ids[index])
				show_equipment()
				if error != OK: detail.text = "Equipment could not be saved."
			)
	for stat in ["vitality", "posture"]:
		var amount := 25 if stat == "vitality" else 20
		var button := menu_button("Train %s +%d / 1 skill point (%d/10)" % [stat, amount, progress.data.upgrades[stat]], func():
			var error := progress.upgrade(stat)
			show_equipment()
			if error != OK: detail.text = "Training could not be saved."
		, "Improve this attribute in single player.", list, true)
		button.disabled = progress.data.skill_points <= 0 or progress.data.upgrades[stat] >= 10
	for number in range(1, 4):
		var title := "Set %d" % number
		var row := HBoxContainer.new()
		list.add_child(row)
		var save_button := menu_button("Save " + title, func():
			var error := progress.save_loadout(title)
			show_equipment()
			detail.text = "Loadout saved." if error == OK else "Save failed."
		, "", row, true)
		save_button.custom_minimum_size.x = 200
		var load_button := menu_button("Use " + title, func():
			var error := progress.use_loadout(title)
			show_equipment()
			detail.text = "Loadout equipped." if error == OK else "Load failed."
		, "", row, true)
		load_button.disabled = not progress.data.loadouts.has(title)
		load_button.custom_minimum_size.x = 200
	menu_button("Back", show_supplies, "", null, true)
	focus_first()

func purchase_flask() -> void:
	var error := PlayerProgress.current().purchase_flask()
	show_supplies()
	detail.text = "Vitality Flask added to your inventory." if error == OK else "Purchase could not be saved. Nothing was charged."

func show_multiplayer() -> void:
	begin_page("multiplayer", "Multiplayer")
	menu_button("Practice PvP", func(): show_online_mode("practice"), "Private practice. No ranked results or progression rewards.")
	menu_button("Private Online",show_private_online,"Private-server account and invitation rooms. Development preview.")
	menu_button("Classic", func(): show_online_mode("classic"), "Online PvP without rank-based results.")
	menu_button("Ranked", func(): show_online_mode("ranked"), "Competitive online duels against players at your level.")
	menu_button("Back", show_main)
	focus_first()

func show_online_mode(id: String) -> void:
	if id == "practice":
		begin_page("lan", "Private LAN Practice")
		paragraph("Connect on the same Wi-Fi, mark Ready, then let the host start practice. Private practice uses temporary supplies.")
		var scroll := MenuScroll.new()
		scroll.name = "LanRoomScroll"
		scroll.custom_minimum_size = Vector2(440, 220)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		menu_column.add_child(scroll)
		var lobby := LanLobby.new()
		lobby.name = "LanRoom"
		lobby.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(lobby)
		menu_button("Back", show_multiplayer)
		focus_first()
		return
	begin_page("online_" + id, {"practice": "Practice PvP", "classic": "Classic", "ranked": "Ranked"}[id])
	paragraph({"practice": "Private matches for practice. No rewards or ranked results; temporary supplies do not use your inventory.", "classic": "Online duels without rank-based results.", "ranked": "Competitive duels with players of the same level."}[id])
	paragraph("\nOnline play is currently unavailable.")
	menu_button("Back", show_multiplayer)
	focus_first()

func show_private_online() -> void:
	begin_page("online_private","Private Online — Preview")
	paragraph("Use your private server account and an invitation code. Practice uses temporary supplies and gives no rewards.")
	var scroll := MenuScroll.new()
	scroll.name = "OnlineRoomScroll"
	scroll.custom_minimum_size = Vector2(0,280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_column.add_child(scroll)
	var lobby := OnlineLobby.new()
	lobby.name = "OnlineRoom"
	lobby.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lobby)
	menu_button("Back",show_multiplayer)
	focus_first()

func show_dev_mode() -> void:
	if not GameSession.dev_mode_available():
		show_main()
		return
	begin_page("dev_mode", "Dev Mode")
	breadcrumb.text = "DEV MODE  /  BOSS TESTING"
	paragraph("Test any boss. Free supplies; no rewards or saved results.")
	menu_button("Training / Free Mode",func(): GameSession.current().start_sandbox(),"Control every available model in the testing courtyard.",null,true)
	var candidate := CheckButton.new()
	candidate.text = "Preview unfinished art (Dev only)"
	candidate.clip_text = true
	candidate.button_pressed = GameSession.current().dev_art_candidates
	candidate.toggled.connect(func(enabled: bool): GameSession.current().dev_art_candidates = enabled)
	menu_column.add_child(candidate)
	var base_choice := OptionButton.new()
	base_choice.add_item("Player base 1 — Original")
	base_choice.add_item("Player base 2 — Samurai")
	base_choice.select(1 if GameSession.current().base_character_choice == "samurai" else 0)
	base_choice.item_selected.connect(func(index: int):
		# Dev-only visual inspection does not grant ownership or persist selection.
		GameSession.current().base_character_choice = "samurai" if index == 1 else "original")
	menu_column.add_child(base_choice)
	modifier_choice()
	# Keep the complete page in one scroll, rather than collapsing a nested one.
	var list := menu_column
	for boss in GameSession.BOSSES:
		var id: String = boss.id
		var button := menu_button(boss.name, func(): GameSession.current().open_dev_boss(id), "Start boss test without a campaign unlock.", list, true)
		button.disabled = not ResourceLoader.exists(GameSession.current().reflection_scene(id))
	menu_button("Back", show_main, "", null, true)
	focus_first()

func show_reflections() -> void:
	begin_page("reflections", "Reflection Of Strength")
	modifier_choice()
	paragraph("Defeat a story or event boss to unlock its permanent rematch.")
	var rules := text_label(menu_column, "FREE RETRIES  /  NO REWARDS  /  TEMPORARY SUPPLIES", 10, GOLD)
	rules.custom_minimum_size.y = 24
	var scroll := MenuScroll.new()
	scroll.custom_minimum_size = Vector2(440, 140)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var session := GameSession.current()
	for boss in GameSession.BOSSES:
		var id: String = boss.id
		var unlocked: bool = session.unlocked_bosses.has(id)
		var available := session.reflection_available(id)
		var suffix := "" if available else ("  /  COMING SOON" if unlocked else "  /  LOCKED")
		var button := menu_button(boss.name + suffix, func(): session.open_reflection(id), "Practice rematches never award progression or spend real inventory.", list, true)
		button.disabled = not available
		button.tooltip_text = "Encounter content is not available yet." if unlocked and not available else "Defeat this boss in the campaign or Optional Challenges."
		var record: Dictionary = OfflineRecords.current().records.get("reflection:" + id, {})
		if not record.is_empty(): button.tooltip_text += "\nBest %.1fs / Perfect deflects %d" % [record.best_time, record.deflects]
	menu_button("Trials / Personal Records", show_trials, "Chain unlocked bosses. No rewards, no actual stock used.", null, true)
	menu_button("Back", show_main, "", null, true)
	focus_first()

func show_trials() -> void:
	begin_page("trials", "Trials of the Fallen")
	modifier_choice()
	paragraph("Select 2+ bosses in listed order. Resources carry forward. Defeat restarts the trial. Supplies are temporary.")
	var selected: Array[String] = []
	var list := equipment_list()
	(list.get_parent() as ScrollContainer).custom_minimum_size.y = 130
	var start := Button.new()
	for boss in GameSession.BOSSES:
		if not GameSession.current().reflection_available(boss.id): continue
		var toggle := CheckButton.new()
		toggle.text = boss.name
		toggle.button_pressed = true
		selected.append(boss.id)
		list.add_child(toggle)
		toggle.toggled.connect(func(value: bool):
			if value: selected.append(boss.id)
			else: selected.erase(boss.id)
			start.disabled = selected.size() < 2
		)
	start.text = "Start Trial"
	start.disabled = selected.size() < 2
	menu_column.add_child(start)
	start.pressed.connect(func():
		var ordered: Array[String] = []
		for boss in GameSession.BOSSES:
			if selected.has(boss.id): ordered.append(boss.id)
		GameSession.current().start_gauntlet(ordered)
	)
	menu_button("Personal Records", show_records, "Clear times and perfect deflects; no economic rewards.", null, true)
	menu_button("Back", show_reflections, "", null, true)
	focus_first()

func show_records() -> void:
	begin_page("records", "Personal Records")
	var list := equipment_list()
	var records := OfflineRecords.current().records
	if records.is_empty(): text_label(list, "Clear a Reflection or Trial to set a record.", 14)
	for id in records:
		var label := text_label(list, "%s\nBest %.1fs / Perfect deflects %d" % [str(id).replace("_", " "), records[id].best_time, records[id].deflects], 13)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 420
	menu_button("Back", show_trials)
	focus_first()

func show_options() -> void:
	begin_page("options", "Options")
	paragraph("Choose a category.")
	settings_panel = SettingsPanel.new()
	menu_column.add_child(settings_panel)
	menu_button("Back to Main Menu", show_main)
	focus_first()

func navigate_back() -> void:
	if page.begins_with("online_"): show_multiplayer()
	else:
		match page:
			"lan": show_multiplayer()
			"stage_preview": show_campaign()
			"campaign", "offline_duels": show_single_player()
			"supplies": show_campaign()
			"equipment": show_supplies()
			"store": show_main()
			"trials": show_reflections()
			"records": show_trials()
			_: show_main()

func showcase_hit(point: Vector2) -> bool:
	var available := get_viewport().get_visible_rect().size
	return Rect2(Vector2(available.x * .5, 128), Vector2(available.x * .5, maxf(0, available.y * .86 - 128))).has_point(point)

func rotate_showcase(distance: float) -> void:
	if is_instance_valid(hero):
		hero.rotation.y = wrapf(hero.rotation.y + distance / (get_viewport().get_visible_rect().size.x * .5) * TAU, -PI, PI)

func _input(event: InputEvent) -> void:
	# Only captured drags run before the GUI. Starting a gesture is left to
	# unhandled input so menu widgets and modal dialogs get first refusal.
	if showcase_pointer == -1 or event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch and event.index == showcase_pointer and not event.pressed:
		showcase_pointer = -1
	elif event is InputEventScreenDrag and event.index == showcase_pointer:
		rotate_showcase(event.relative.x)
	elif showcase_pointer == -2 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		showcase_pointer = -1
	elif showcase_pointer == -2 and event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT: rotate_showcase(event.relative.x)
		else: showcase_pointer = -1
	else: return
	get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_PAUSED]: showcase_pointer = -1

func _unhandled_input(event: InputEvent) -> void:
	if event.device != InputEvent.DEVICE_ID_EMULATION and showcase_pointer == -1:
		if event is InputEventScreenTouch and event.pressed and showcase_hit(event.position):
			showcase_pointer = event.index
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and showcase_hit(event.position):
			showcase_pointer = -2
			get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if page == "options":
			if not is_instance_valid(settings_panel) or not settings_panel.navigate_back(): navigate_back()
		elif page != "main": navigate_back()
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if page == "lan": NetworkManager.current().leave()
	if page == "online_private": OnlineSessionController.current().leave_room()

func _process(delta: float) -> void:
	elapsed += delta
	var torso: Node3D = hero.visual.get_node("UpperBody")
	var reduced: bool = GamePreferences.current().data.reduced_motion
	torso.position.y = 1.0 if reduced else 1.0 + sin(elapsed * 1.4) * 0.008
	torso.rotation.y = showcase_torso_y if reduced else showcase_torso_y + sin(elapsed * 0.65) * 0.018
	var pointer := get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)
	var camera_target := showcase_camera_origin
	if not reduced: camera_target += Vector3(clampf(pointer.x, -0.5, 0.5) * 0.07, -clampf(pointer.y, -0.5, 0.5) * 0.04, 0)
	camera.position = camera.position.lerp(camera_target, 1.0 - exp(-3 * delta))
	camera.look_at(showcase_focus)


func apply_safe_hud() -> void:
	showcase_pointer = -1
	layout_menu()
	for control in [menu_scroll,detail,breadcrumb]:
		if is_instance_valid(control) and control.has_meta("safe_offsets"): control.remove_meta("safe_offsets")
	ControlLayout.apply_hud(self)

func layout_menu() -> void:
	if not is_inside_tree() or not is_instance_valid(menu_scroll): return
	var available := get_viewport().get_visible_rect().size
	var left := available.x * .05
	var width := minf(available.x*.9,maxf(300,available.x*(.72 if page == "dev_mode" else .43)))
	var header_scale := clampf(available.y/720.0,.55,1.0)
	var top := 232*header_scale
	menu_scroll.position = Vector2(left,top)
	menu_scroll.size = Vector2(width,maxf(80,available.y-top-80))
	menu_column.custom_minimum_size.x = 0
	menu_divider.position = Vector2(left+2,198*header_scale)
	menu_divider.size.x = width-2
	breadcrumb.position = Vector2(left+2,204*header_scale)
	detail.position = Vector2(left+16,available.y-68)
	detail.size = Vector2(width-32,40)
	menu_footer.position = Vector2(left+2,available.y-24)
	for index in range(brand_controls.size()):
		brand_controls[index].position.x = left+(-12 if index == 1 else 0)
		brand_controls[index].scale = Vector2.ONE*header_scale
		brand_controls[index].position.y = [48.0,66.0,98.0,165.0][index]*header_scale

func show_move_practice() -> void:
	begin_page("move_practice", "Focused Practice")
	var list := equipment_list()
	for kind in ["light", "cross_cut", "double_cut", "overhead_cut", "thrust", "sweep", "grab", "spin"]:
		menu_button(kind.replace("_", " ").capitalize(), func(): GameSession.current().start_move_practice(kind), "Repeat this move. No rewards or owned supplies spent.", list, true)
	menu_button("Back", show_single_player)
	focus_first()

func modifier_choice() -> void:
	var choice := OptionButton.new()
	var ids := ["standard", "fragile", "iron", "no_items"]
	for label in ["Standard", "Fragile: 65% vitality", "Iron: one heart", "No items"]: choice.add_item(label)
	choice.select(ids.find(GameSession.current().challenge_modifier))
	choice.item_selected.connect(func(index): GameSession.current().challenge_modifier = ids[index])
	menu_column.add_child(choice)

func show_optional() -> void:
	begin_page("optional", "Optional Challenges")
	modifier_choice()
	var list := equipment_list()
	for id in CampaignCatalog.OPTIONAL:
		var entry: Dictionary = CampaignCatalog.OPTIONAL[id]
		var button := menu_button(entry.title, func(): GameSession.current().start_optional(id), entry.goal, list, true)
		button.disabled = not PlayerProgress.current().data.cleared_stages.has(6)
	menu_button("Outfit rewards", show_cosmetics, "Equip unlocked challenge colors.", null, true)
	menu_button("Back", show_single_player, "", null, true)
	focus_first()

func show_cosmetics() -> void:
	begin_page("cosmetics", "Outfit colors")
	var list := equipment_list()
	for id in ["default", "veil_dancer", "twin_beasts", "father_memory", "ash_demon"]:
		var button := menu_button(id.replace("_", " ").capitalize(), func():
			if GamePreferences.current().set_option("outfit", id) == OK: detail.text = "Outfit color equipped for your next match."
		, "", list, true)
		button.disabled = id != "default" and not GameSession.current().unlocked_bosses.has(id)
	menu_button("Back", show_optional)
	focus_first()
