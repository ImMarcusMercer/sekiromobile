extends SceneTree

func _initialize() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	var prefs := GamePreferences.current()
	var original := prefs.data.duplicate(true)
	var original_path := prefs.save_path
	prefs.save_path = "user://graphics_test_%d.cfg" % OS.get_process_id()
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	assert(GraphicsQuality.set_preset("low") == OK)
	assert(Engine.max_fps == 30 and is_equal_approx(root.scaling_3d_scale, 0.6))
	assert(GraphicsQuality.particle_count(100) == 35)
	var light := DirectionalLight3D.new()
	light.shadow_enabled = true
	root.add_child(light)
	await process_frame
	await process_frame
	assert(not light.shadow_enabled)
	assert(GraphicsQuality.set_preset("high") == OK)
	assert(light.shadow_enabled and Engine.max_fps == 60)
	assert(GraphicsQuality.particle_count(100) == 100)
	assert(prefs.set_option("render_scale", 0.75) == OK)
	assert(prefs.data.graphics_preset == "custom")
	assert(prefs.set_option("render_scale", NAN) == ERR_INVALID_PARAMETER)
	assert(prefs.set_option("fps_limit", 17) == ERR_INVALID_PARAMETER)
	prefs.load_settings()
	assert(prefs.data.graphics_preset == "custom" and is_equal_approx(prefs.data.render_scale, 0.75))
	var legacy:=ConfigFile.new();legacy.set_value("settings","graphics_preset","custom");legacy.set_value("settings","render_scale",.75)
	assert(legacy.save(prefs.save_path)==OK);prefs.load_settings()
	assert(GraphicsQuality.environment_level()=="medium" and prefs.data.environment_detail==1,"Legacy Custom profiles must not silently select High")
	assert(prefs.set_option("environment_detail",0)==OK)
	assert(GraphicsQuality.environment_level()=="low")
	assert(prefs.set_option("vegetation_density",.4)==OK)
	assert(prefs.set_option("effects_quality",0)==OK)
	assert(prefs.set_option("environment_detail",3)==ERR_INVALID_PARAMETER)
	assert(prefs.set_option("vegetation_density",NAN)==ERR_INVALID_PARAMETER)
	prefs.load_settings()
	assert(prefs.data.environment_detail==0 and is_equal_approx(prefs.data.vegetation_density,.4) and prefs.data.effects_quality==0)
	var panel := SettingsPanel.new()
	root.add_child(panel)
	panel.open_section("graphics")
	assert(panel.list.find_children("*", "OptionButton", true, false).size() == 5)
	assert(GraphicsQuality.set_preset("medium") == OK)
	assert(light.shadow_enabled and is_equal_approx(root.scaling_3d_scale, 0.8))
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-graphics-settings.png")
	panel.queue_free()
	light.queue_free()
	for path in ["res://scenes/MainMenu.tscn", "res://scenes/Main.tscn"]:
		GameSession.current().mode = "test"
		assert(GraphicsQuality.set_preset("low") == OK)
		var scene = load(path).instantiate()
		root.add_child(scene)
		await process_frame
		await process_frame
		for sun in scene.find_children("*", "DirectionalLight3D", true, false): assert(not sun.shadow_enabled)
		assert(GraphicsQuality.set_preset("high") == OK)
		for sun in scene.find_children("*", "DirectionalLight3D", true, false): assert(sun.shadow_enabled)
		scene.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs.save_path))
	prefs.save_path = original_path
	prefs.data = original
	prefs.changed.emit()
	print("PASS: graphics presets, live viewport/light changes, density, validation, persistence and settings UI")
	quit()
