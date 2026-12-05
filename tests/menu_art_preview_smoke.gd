extends SceneTree

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle(frames := 6) -> void:
	for i in range(frames): await process_frame

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_art_preview")
	root.get_node("CombatSound").effects_enabled = false
	var progress := PlayerProgress.current()
	var saved := progress.data.duplicate(true)
	var session := GameSession.current()
	var arts: Array = session.art_slots.duplicate(); var items: Array = session.item_slots.duplicate()
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	await settle()
	Engine.time_scale = 4
	var results := []
	for model in ["original","samurai"]:
		session.base_character_choice = model
		for id in SkillCatalog.ARTS:
			menu.start_art_preview(id)
			var demo = menu.art_demo; var actor: Fighter = demo.actor
			assert(demo.started and actor.is_physics_processing() and not actor.combat_locked)
			assert(actor.combatant_state != null and actor.item_state() != session)
			var definition: Dictionary = SkillCatalog.ARTS[id]
			if definition.has("weapon"):
				assert(actor.weapon_controller.mode == definition.weapon)
				assert(actor.anim_player.assigned_animation == "arsenal/"+id,"Weapon Arts must use their gameplay-retimed clip")
			elif id == "one_mind":
				assert(actor.art_preparing and actor.anim_player.assigned_animation == "arsenal/one_mind_hold")
			else: assert(actor.anim_player.assigned_animation == definition.animation)
			var initial: Vector3 = actor.global_position
			var target_hp: float = demo.target.hp
			for frame in range(180):
				if demo.completed: break
				await physics_frame
			assert(demo.completed,"Every Art preview must reach recovery: "+id)
			assert(demo.target.hp == target_hp and actor.hp == actor.health_cap(),"Preview must not damage participants")
			if id == "one_mind":
				assert(demo.released and demo.finish_requested)
				var finish := false
				for event in actor.journal.events:
					if event.action == "one_mind_finish_begin": finish = true
				assert(finish,"The real One Mind finisher must execute")
			if id in ["one_mind","spear_pierce"]: assert(actor.global_position.distance_to(initial) > .5,"Real dash/lunge movement must execute")
			assert(progress.data == saved and session.art_slots == arts and session.item_slots == items and session.mode == "menu")
			results.append(model+"/"+id)
			menu.show_store("arts"); await settle()
			assert(not is_instance_valid(menu.art_demo))
			assert(menu.stage_root.find_children("*","CharacterBody3D",true,false).size() == 1,"Stop must remove the aim reference")
			assert(menu.hero.combat_locked and not menu.hero.is_physics_processing())
	# Exercise the actual store button, Replay and Back route as well as APIs.
	menu.screens.select_product("one_mind")
	for button in menu.screens.details.find_children("*","Button",true,false):
		if button.text == "Preview animation": button.pressed.emit(); break
	assert(menu.page == "art_preview" and menu.screens.preview_visible())
	menu.start_art_preview("mortal_draw"); assert(menu.art_demo.started)
	var root_rotation: Vector3 = menu.hero.rotation
	menu.rotate_showcase(100)
	assert(menu.art_demo.orbit != 0 and menu.hero.rotation.is_equal_approx(root_rotation),"Preview drag must orbit the camera without altering gameplay root orientation")
	menu.navigate_back(); await settle(); assert(menu.page == "store" and menu.store_category == "arts")
	menu.start_art_preview("one_mind")
	for dimensions in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1600,900),Vector2i(1920,1200),Vector2i(2400,1080),Vector2i(2340,1080)]:
		root.size = dimensions; await settle()
		var bounds := root.get_visible_rect()
		assert(bounds.encloses(menu.screens.shell.get_node("Layout/Footer").get_global_rect()),"Art preview footer must remain accessible")
		assert(bounds.encloses(menu.screens.preview.get_global_rect()),"Art preview must fit the viewport")
	Engine.time_scale = 1
	print("PASS in-game Art previews: ",results.size()," model/Art cases, actual weapon clips, One Mind hold/release/finisher, dash/lunge, temporary state, Replay/Back, orbit, six layouts and cleanup")
	menu.queue_free(); await settle(); quit()
