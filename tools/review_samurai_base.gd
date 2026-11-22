extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("samurai_base")
	GameSession.current().base_character_choice = "samurai"
	root.size = Vector2i(1280, 900)
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.playing = false
	DirAccess.make_dir_recursive_absolute("res://docs/visual_rebuild/evidence/samurai-base")
	for clip in ["idle", "block", "light"]:
		preview.select_clip(clip)
		preview.elapsed = .2
		preview.sample()
		for view in [0, 1, 2]:
			preview.set_view(view)
			for frame in range(15): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/visual_rebuild/evidence/samurai-base/"+clip+"-"+str(view)+".png")
	assert(preview.actor.base_character.find_child("SamuraiModel", true, false) != null)
	print("PASS second Samurai base: player uses imported rig; preview clips render")
	preview.queue_free()
	await process_frame
	quit()
