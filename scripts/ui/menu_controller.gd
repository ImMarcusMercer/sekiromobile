extends "res://scripts/main_menu.gd"

var screens: Control
var stage_root: Node3D
var controller_bindings = preload("res://scripts/ui/menu_input_bindings.gd").new()
var cinematic_atmosphere: Node3D
var return_tween: Tween
var art_demo: Node
var preview_art_id := ""

func start_art_preview(id: String) -> void:
	if not SkillCatalog.ARTS.has(id): return
	preview_art_id = id
	screens.open("art_preview",page != "art_preview")
	create_showcase({})
	art_demo = preload("res://scripts/ui/menu_art_preview.gd").new()
	add_child(art_demo); art_demo.setup(self,id)

func stop_art_preview() -> void:
	if not is_instance_valid(art_demo): return
	art_demo.cleanup(); art_demo.queue_free(); art_demo = null
	create_showcase({})

func rotate_showcase(distance: float) -> void:
	if is_instance_valid(art_demo):
		art_demo.orbit += distance/(get_viewport().get_visible_rect().size.x*.5)*TAU
		return
	super.rotate_showcase(distance)

func build_stage() -> void:
	super.build_stage()
	# A restrained studio instead of loading gameplay scenery in the menu.
	for child in get_children():
		if child is MeshInstance3D: remove_child(child); child.queue_free()
		if child is WorldEnvironment:
			child.environment.background_color = Color("#0b1216")
			child.environment.ambient_light_energy = .38
	stage_box(Vector3(1.08,-.14,0),Vector3(80,.2,80),stage_material(Color("#080c0f")))
	cinematic_atmosphere = preload("res://scripts/ui/menu_studio_atmosphere.gd").new()
	add_child(cinematic_atmosphere)
	for light in get_children():
		if light is DirectionalLight3D:
			light.light_color = Color("#ffe3b9"); light.light_energy = 1.25
func _ready() -> void:
	if NetworkManager.current().cli_server:
		set_process(false); queue_free(); return
	controller_bindings.apply()
	ThemeAudio.current().set_context("menu")
	CombatAudio.stop_effects()
	GameSession.current().mode = "menu"
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	build_stage()
	var layer := CanvasLayer.new(); add_child(layer)
	screens = preload("res://scripts/ui/menu_screens.gd").new()
	layer.add_child(screens)
	screens.setup(self)
	stage_confirmation = ConfirmationDialog.new()
	stage_confirmation.theme = UITheme.dialog()
	stage_confirmation.theme.merge_with(preload("res://assets/ui/themes/menu_theme.tres"))
	stage_confirmation.ok_button_text = "Start Match"
	stage_confirmation.cancel_button_text = "Cancel"
	stage_confirmation.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_confirmation.get_label().custom_minimum_size.x = 420
	add_child(stage_confirmation)
	stage_confirmation.confirmed.connect(confirm_stage_start)
	stage_confirmation.canceled.connect(func(): pending_stage_id = 0; screens.restore_focus())
	PlayerProgress.current().changed.connect(refresh_player_model)
	GamePreferences.current().changed.connect(func(): screens.layout())
	get_viewport().size_changed.connect(func(): screens.layout())
	show_main()
	var destination := GameSession.current().menu_destination
	GameSession.current().menu_destination = ""
	if not destination.is_empty(): screens.open(destination)

func create_showcase(entry: Dictionary) -> void:
	showcase_pointer = -1
	if is_instance_valid(hero):
		hero.get_parent().remove_child(hero); hero.queue_free()
	showcase_enemy = entry.has("style")
	hero = Fighter.new(); hero.name = "EnemyShowcase" if showcase_enemy else "MenuPlayer"
	hero.is_player = not showcase_enemy
	hero.use_profile_character = false
	hero.base_character_model = str(entry.get("character",GameSession.current().base_character_choice))
	hero.ai_style = str(entry.get("style","balanced"))
	if not str(entry.get("boss","")).is_empty(): hero.set_meta("boss_model_role",str(entry.boss))
	if hero.ai_style in ["shinobi","illusion"]: hero.character_variant = "female"
	hero.position = Vector3(1.08,0,0)
	(stage_root if is_instance_valid(stage_root) else self).add_child(hero)
	hero.rotation.y = PI-.22
	hero.set_physics_process(false); hero.combat_locked = true
	hero.anim_player.play("idle")
	if showcase_enemy: EnemyAppearance.configure(hero,hero.ai_style)
	hero.base_character.pose_driver.portrait_raised_elbow = false
	hero.base_character.pose_driver.portrait_head_turn = 0
	hero.base_character.pose_driver.portrait_head_pitch = 0
	if not showcase_enemy:
		var old := hero.base_character.pose_driver
		old.active = false; old.get_parent().remove_child(old); old.queue_free()
		var pose = preload("res://scripts/ui/menu_cinematic_pose.gd").new()
		hero.base_character.skeleton.add_child(pose)
		pose.setup(hero,hero.base_character.skeleton)
		hero.base_character.pose_driver = pose
		var adapter = hero.base_character.get_node_or_null("SamuraiSecondBase")
		if adapter != null:
			# skeleton_updated also fires for the unmodified source pose. Drive
			# this menu's native rig only after its final IK modifier completes.
			if pose.rig.skeleton_updated.is_connected(adapter.sync_pose): pose.rig.skeleton_updated.disconnect(adapter.sync_pose)
			pose.modification_processed.connect(adapter.sync_pose)
		pose.cinematic = is_instance_valid(screens) and page == "main"
		if pose.cinematic: hero.rotation.y = PI+.05
	showcase_torso_y = 0
	showcase_camera_origin = Vector3(1.08,1.8,5.6)
	showcase_focus = Vector3(1.08,1.4,0)
	showcase_fov = 36
	if hero.ai_style == "colossus":
		showcase_camera_origin = Vector3(1.08,2.6,6.3); showcase_focus.y = 1.9
	if hero.ai_style == "dragon": showcase_camera_origin.z = 7
	if is_instance_valid(camera): camera.fov = showcase_fov
	fit_showcase.call_deferred(hero)
	if is_instance_valid(screens): update_cinematic_pose()

func update_cinematic_pose() -> void:
	if not is_instance_valid(hero) or not is_instance_valid(screens): return
	var enabled: bool = page == "main" and not showcase_enemy
	var pose = hero.base_character.pose_driver
	if "cinematic" in pose:
		if enabled and not pose.cinematic:
			hero.rotation.y = PI+.05; pose.clock = 0; fit_showcase.call_deferred(hero)
		pose.cinematic = enabled
		pose.hold_static = bool(GamePreferences.current().data.reduced_motion) or float(GamePreferences.current().data.render_scale) <= .75
	if is_instance_valid(cinematic_atmosphere): cinematic_atmosphere.configure(enabled)

func return_cinematic_view() -> void:
	showcase_pointer = -1
	if return_tween != null and return_tween.is_valid(): return_tween.kill()
	var target := PI+.05 if page == "main" else PI-.22
	hero.rotation.y = target+wrapf(hero.rotation.y-target,-PI,PI)
	return_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return_tween.tween_property(hero,"rotation:y",target,.45)

func begin_showcase_drag(pointer: int) -> void:
	if return_tween != null and return_tween.is_valid(): return_tween.kill()
	showcase_pointer = pointer

func fit_showcase(actor) -> void:
	if not is_inside_tree() or not is_instance_valid(actor) or actor != hero or not is_instance_valid(camera): return
	var bounds := AABB(); var found := false
	if page == "main" and not showcase_enemy:
		# Skinned Samurai meshes carry very large bind-pose AABBs. Frame the
		# established humanoid scale plus the actual mounted weapon instead.
		bounds = actor.visual.global_transform*AABB(Vector3(-.75,-.04,-.65),Vector3(1.5,2.60,1.15))
		found = true
	for mesh in actor.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree() or mesh.mesh == null: continue
		if page == "main" and not showcase_enemy and not actor.katana_model.is_ancestor_of(mesh): continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	if not found: return
	var aspect := 1.0
	if is_instance_valid(screens): aspect = maxf(.4,screens.viewport.size.x/float(maxi(1,screens.viewport.size.y)))
	var tangent := tan(deg_to_rad(showcase_fov*.5))
	var distance := maxf((bounds.size.y*.5+.18)/tangent,(bounds.size.x*.5+.18)/(tangent*aspect))+bounds.size.z*.5
	showcase_focus = bounds.get_center()
	showcase_camera_origin = showcase_focus+Vector3(0,.18,maxf(3.5,distance))
	if page == "main" and not showcase_enemy:
		var offset := Vector3(distance*tangent*aspect*.46,0,0)
		showcase_focus -= offset; showcase_camera_origin -= offset

func refresh_player_model() -> void:
	if not is_instance_valid(screens): return
	screens.refresh_profile()
	if showcase_enemy or screens.preview_character != "": return
	if hero.base_character_model != GameSession.current().base_character_choice: create_showcase({})

func choose_store_character(id: String) -> void:
	var progress := PlayerProgress.current()
	if progress.owns_character(id):
		var result := progress.equip_character(id)
		show_store("characters")
		detail.text = "Character equipped for your next match." if result == OK else "Selection could not be saved."
		return
	if is_instance_valid(character_purchase) and character_purchase.visible: return
	if is_instance_valid(character_purchase): character_purchase.queue_free()
	character_purchase = ConfirmationDialog.new()
	character_purchase.theme = UITheme.dialog(); character_purchase.theme.merge_with(screens.shell.theme)
	character_purchase.title = "Unlock character"
	character_purchase.dialog_text = "Unlock and equip %s for %d credits?\nAppearance only. Combat statistics are unchanged." % [StoreCatalog.CHARACTERS[id].name,StoreCatalog.CHARACTERS[id].price]
	character_purchase.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	character_purchase.get_label().custom_minimum_size.x = 390
	character_purchase.confirmed.connect(func():
		var result := progress.purchase_character(id)
		show_store("characters")
		detail.text = "Character unlocked and equipped." if result == OK else store_error(result))
	character_purchase.canceled.connect(screens.restore_focus)
	add_child(character_purchase); character_purchase.popup_centered(Vector2i(460,210))

func _process(delta: float) -> void:
	if not is_instance_valid(screens) or not screens.preview_visible(): return
	if is_instance_valid(art_demo):
		art_demo.update_camera(delta); return
	if page == "main" and not showcase_enemy:
		camera.position = camera.position.lerp(showcase_camera_origin,1.0-exp(-8*delta)); camera.look_at(showcase_focus)
		return
	if hero.anim_player.current_animation in ["idle",""]: super._process(delta)
	else:
		camera.position = showcase_camera_origin; camera.look_at(showcase_focus)

func show_main() -> void: screens.open("main")
func show_single_player() -> void: screens.open("single_player")
func show_campaign() -> void: screens.open("campaign")
func show_store(category := "") -> void:
	if category in ["items","arts","characters"]: screens.switch_store(category)
	else: screens.open("store")
func show_equipment() -> void: screens.open("equipment")
func show_supplies() -> void: screens.open("supplies")
func show_reflections() -> void: screens.open("reflections")
func show_trials() -> void: screens.open("trials")
func show_records() -> void: screens.open("records")
func show_optional() -> void: screens.open("optional")
func show_cosmetics() -> void: screens.open("cosmetics")
func show_offline_duels() -> void: screens.open("offline_duels")
func show_move_practice() -> void: screens.open("move_practice")
func show_multiplayer() -> void: screens.open("multiplayer")
func show_private_online() -> void: screens.open("online_private")
func show_online_mode(id: String) -> void: screens.open("lan" if id == "practice" else "online_"+id)
func show_options() -> void: screens.open("options")
func show_dev_mode() -> void:
	if GameSession.dev_mode_available(): screens.open("dev_mode")
func preview_stage(id: int) -> void:
	if PlayerProgress.current().stage_unlocked(id):
		selected_stage_id = id
		screens.chapter = (id-1)/6
		screens.open("stage_preview")
func navigate_back() -> void: screens.back()
func focus_first() -> void: screens.restore_focus()
func apply_safe_hud() -> void:
	if is_instance_valid(screens): screens.layout()
func layout_menu() -> void:
	if is_instance_valid(screens): screens.layout()
func showcase_hit(point: Vector2) -> bool:
	return is_instance_valid(screens) and screens.preview_visible() and screens.preview.get_global_rect().has_point(point)
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED: controller_bindings.release()
	elif what == NOTIFICATION_ENABLED and is_inside_tree(): controller_bindings.apply()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_PAUSED]: showcase_pointer = -1
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(screens): screens.back()
func _exit_tree() -> void:
	controller_bindings.release()
	super._exit_tree()
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not stage_confirmation.visible: screens.back()
		get_viewport().set_input_as_handled(); return
	if event.device == InputEvent.DEVICE_ID_EMULATION or showcase_pointer != -1: return
	if event is InputEventScreenTouch and event.pressed and showcase_hit(event.position):
		showcase_pointer = event.index; get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and showcase_hit(event.position):
		showcase_pointer = -2; get_viewport().set_input_as_handled()
