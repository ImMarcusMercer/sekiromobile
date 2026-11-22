extends SceneTree

const FOLDER := "res://docs/ai_evidence"

func _initialize() -> void: call_deferred("capture")

func screenshot(name_: String) -> void:
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(FOLDER+"/"+name_+".png") == OK)

func capture() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("mortal_review")
	var prefs := GamePreferences.current()
	prefs.data.downloaded_boss_models = true
	prefs.data.advanced_enemy_ai = true
	prefs.data.expanded_boss_weapons = true
	prefs.data.controls_tutorial_dismissed = true
	prefs.data.pause_unfocused = false
	GameSession.current().base_character_choice = "samurai"
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var menu = load(GameSession.MENU_SCENE).instantiate()
	root.add_child(menu)
	await screenshot("mortal-blade-menu")
	var editor := ButtonMappingEditor.new()
	root.add_child(editor)
	editor.select_control("attack")
	editor.resize_selected(1.6)
	await screenshot("button-resizing")
	editor.queue_free()
	menu.queue_free()
	await process_frame
	for entry in [["marsh_colossus","hammer","hammer_slam"],["storm_heir","bow","bow_charged"],["bridge_guardian","spear","spear_delayed"]]:
		var session := GameSession.current()
		session.mode = "reflection"
		session.boss_id = entry[0]
		session.dev_boss_test = true
		session.base_character_choice = "samurai"
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		scene.enemy.set_physics_process(false)
		scene.player.set_physics_process(false)
		scene.set_process(false)
		scene.encounter_mechanics.set_process(false)
		scene.player.position = Vector3(-1,.1,1.8)
		scene.enemy.position = Vector3(0,.1,-1.5)
		scene.enemy.visual.rotation = Vector3.ZERO
		scene.enemy.set_meta("generate_weapon_clips",true)
		scene.enemy.think(.01)
		assert(ResourceSaver.save(scene.enemy.anim_player.get_animation_library("weapons"),"res://assets/characters/animations/boss_weapons.tres") == OK)
		scene.enemy.clear_actions()
		var weapon: BossWeaponController = scene.enemy.weapon_controller
		weapon.select_weapon(entry[1])
		assert(weapon.begin(entry[2]))
		scene.enemy.anim_player.pause()
		var definition: Dictionary = BossWeaponDefinitions.ATTACKS[entry[2]]
		for phase in ["anticipation","contact"]:
			var at := float(definition.startup)*(.55 if phase == "anticipation" else 1.0)
			scene.enemy.anim_player.seek(at,true)
			scene.enemy.attack_impact_left = float(definition.startup)-at
			if entry[1] == "bow": weapon.update_string()
			scene.camera.global_position = Vector3(5,3.5,-6.3)
			scene.camera.look_at(scene.enemy.global_position+Vector3.UP*1.35)
			await screenshot(entry[1]+"-"+phase)
		scene.queue_free()
		await process_frame
	print("PASS: captured actual Mortal Blade menu, per-button resizing, and six in-engine weapon pose images")
	quit()
