extends SceneTree

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle(frames := 10) -> void:
	for i in range(frames): await process_frame

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_background")
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	await settle()
	var max_error := 0.0
	for model in ["original","samurai"]:
		GameSession.current().base_character_choice = model
		menu.create_showcase({"character":model}); await settle()
		assert(menu.screens.preview.get_parent() == menu.screens)
		assert(menu.screens.preview.get_global_rect().is_equal_approx(root.get_visible_rect()))
		assert(menu.screens.main_shade.visible and not menu.screens.preview_panel.visible)
		for node in menu.screens.find_children("*","Control",true,false):
			if not node.is_visible_in_tree() or not (node is Label or node is Button): continue
			assert(node.text not in ["THE WAY OF THE SWORD","Reset View","Walk the path. Remember your oath."])
			assert(not "Drag to rotate" in node.text)
		if model == "samurai":
			var adapter = menu.hero.base_character.get_node("SamuraiSecondBase")
			var driver = menu.hero.base_character.pose_driver
			assert(not driver.rig.skeleton_updated.is_connected(adapter.sync_pose))
			assert(driver.modification_processed.is_connected(adapter.sync_pose))
			# Observe the actual automatic modifier/retarget sequence. Calling
			# apply_pose/sync_pose by hand would conceal the render-order bug.
			for fps in [30,144]:
				Engine.max_fps = fps
				for i in range(90):
					await process_frame
					for side in ["L","R"]:
						var actual: Vector3 = adapter.target.to_global(adapter.target.get_bone_global_pose(adapter.find(side+"_hand_"))*adapter.palm_offsets[side])
						var expected: Vector3 = menu.hero.visual.to_global(driver.inspection[side.to_lower()].contact)
						max_error = maxf(max_error,actual.distance_to(expected))
						assert(actual.distance_to(expected) < .025,"Native preview must retain final IK pose between frames")
			var hand_before: Transform3D = adapter.target.get_bone_global_pose(adapter.find("L_hand_"))
			driver.rig.skeleton_updated.emit()
			assert(adapter.target.get_bone_global_pose(adapter.find("L_hand_")).is_equal_approx(hand_before),"Unmodified source updates must not overwrite the native pose")
		menu.show_options(); await settle(); assert(not menu.screens.preview_visible())
		menu.show_store("characters"); await settle()
		assert(menu.screens.preview.get_parent() == menu.screens.preview_panel)
		assert(not menu.screens.main_shade.visible)
		menu.show_main(); await settle()
		assert(menu.screens.preview.get_global_rect().is_equal_approx(root.get_visible_rect()))
	Engine.max_fps = 0
	print("PASS full-screen menu background, removed labels, preview navigation, automatic native pose at 30/144 FPS; max palm residual ",max_error)
	menu.queue_free(); await settle(3); quit()
