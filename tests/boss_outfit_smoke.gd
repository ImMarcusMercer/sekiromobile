extends SceneTree

func _initialize() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	root.size = Vector2i(1280,720)
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	root.get_node("CombatSound").effects_enabled = false
	var scene = load("res://scenes/MainMenu.tscn").instantiate()
	root.add_child(scene)
	for id in [6,12,18,24,30,36,42,48,54]:
		scene.create_showcase(CampaignCatalog.stage(id))
		await process_frame
		await process_frame
		var rig: Skeleton3D = scene.hero.base_character.skeleton
		var found := 0
		for child in rig.get_children():
			if child.has_meta("boss_outfit"):
				found += 1
				assert(child.get_child(0).global_transform.is_finite())
		assert(found >= 1)
		if id in [12, 48] and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-boss-outfit-%d.png" % id)
	scene.queue_free()
	await process_frame
	print("PASS: nine story boss outfits attach to valid bones with finite transforms")
	quit()
