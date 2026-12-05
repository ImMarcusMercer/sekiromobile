extends SceneTree

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle(frames := 8) -> void:
	for frame in range(frames): await process_frame

func matrix_array(value: Transform3D) -> Array:
	return [value.basis.x.x,value.basis.y.x,value.basis.z.x,value.origin.x,value.basis.x.y,value.basis.y.y,value.basis.z.y,value.origin.y,value.basis.x.z,value.basis.y.z,value.basis.z.z,value.origin.z,0,0,0,1]

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_cinematic_smoke")
	DirAccess.make_dir_recursive_absolute("res://art_sources/menu_cinematic")
	DirAccess.make_dir_recursive_absolute("res://docs/menu_pose_evidence")
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	await settle()
	var results := []
	var native_bake := {"fps":10,"duration":8,"frames":[],"rest":{}}
	for model in ["original","samurai"]:
		menu.create_showcase({"character":model}); await settle()
		var driver = menu.hero.base_character.pose_driver
		assert(driver.cinematic)
		var max_grip := 0.0; var max_foot := 0.0; var max_native := 0.0
		var adapter = menu.hero.base_character.get_node_or_null("SamuraiSecondBase")
		for step in range(81):
			driver.clock = step*.1; driver.apply_pose()
			for side in ["l","r"]:
				max_grip = maxf(max_grip,driver.grip_errors[side]); max_foot = maxf(max_foot,driver.foot_errors[side])
			if adapter != null:
				adapter.sync_pose()
				max_native = maxf(max_native,maxf(adapter.hand_errors.L,adapter.hand_errors.R))
				var frame := {"time":step*.1,"bones":{}}
				for bone in range(adapter.target.get_bone_count()):
					var name_: String = adapter.target.get_bone_name(bone)
					var pose: Transform3D = adapter.target.get_bone_global_pose(bone)
					assert(pose.is_finite())
					if step == 0: native_bake.rest[name_] = matrix_array(adapter.target.get_bone_global_rest(bone))
					frame.bones[name_] = matrix_array(pose)
				var mount: Node3D = menu.hero.katana_model
				frame.weapon = matrix_array(adapter.target.global_transform.affine_inverse()*mount.global_transform*adapter.supplied_katana.transform)
				native_bake.frames.append(frame)
		assert(max_grip < .002 and max_foot < .002,"Source-rig contacts/feet must remain planted")
		assert(max_native < .025,"Native Samurai palm targets must remain reachable")
		var zero: Dictionary = driver.sample(0); var end: Dictionary = driver.sample(8)
		for key in zero: assert((zero[key] as Vector3).distance_to(end[key]) < .00001)
		results.append({"model":model,"samples":81,"max_source_grip_error_m":max_grip,"max_source_foot_error_m":max_foot,"max_native_palm_error_m":max_native})
		for preset in ["low","medium","high"]:
			assert(GraphicsQuality.set_preset(preset) == OK); menu.screens.layout(); await settle()
			assert(driver.cinematic)
			assert(driver.hold_static == (preset == "low"))
		menu.hero.rotation.y += 1.2; menu.return_cinematic_view()
		await create_timer(.55).timeout
		assert(absf(angle_difference(menu.hero.rotation.y,PI+.05)) < .01)
		menu.show_options(); await settle(); assert(not driver.cinematic)
		assert(menu.screens.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED)
		menu.show_main(); await settle(); assert(menu.hero.base_character.pose_driver.cinematic)
	var file := FileAccess.open("res://art_sources/menu_cinematic/samurai_native_bake.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(native_bake)); file.close()
	file = FileAccess.open("res://docs/menu_pose_evidence/pose-checks.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"passed":true,"results":results,"loop_endpoints":"PASS","presets":"PASS","reset_view":"PASS","menu_only":"PASS","geometry_self_collision":"Not exhaustive; inspect screenshots"},"\t")); file.close()
	print("PASS cinematic menu: ",results,"; seamless endpoints, three presets, reset view, menu-only activation")
	menu.queue_free(); await settle(); quit()
