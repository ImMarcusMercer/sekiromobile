extends SceneTree

func _initialize() -> void: call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("mortal_branding")
	assert(ProjectSettings.get_setting("application/config/name") == "Mortal Blade")
	assert(root.title.contains("Mortal Blade"))
	if OS.has_feature("windows"):
		print("USER DATA: ",OS.get_user_data_dir())
		assert(OS.get_user_data_dir().replace("\\","/").ends_with("Godot/app_userdata/Sekiro-Mobile v1.5 Three-Arena Combat Prototype"))
	assert(change_scene_to_file(GameSession.MENU_SCENE) == OK)
	await process_frame
	await process_frame
	var menu = current_scene
	var marks := menu.find_children("*","TextureRect",true,false).filter(func(node): return node.texture != null and node.texture.resource_path.ends_with("mortal_blade_mark.svg"))
	assert(marks.size() == 1)
	assert(marks[0].size.x <= 430 and marks[0].size.y <= 133)
	assert(marks[0].get_global_rect().end.y < menu.menu_column.global_position.y)
	print("PASS: Mortal Blade branding, bounded logo layout, legacy Windows save directory retained")
	quit()
