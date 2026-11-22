extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("normal_stance")
	root.size = Vector2i(1280, 900)
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.playing = false
	DirAccess.make_dir_recursive_absolute("res://docs/visual_rebuild/evidence/normal-stance")
	for clip in ["idle", "block"]:
		preview.select_clip(clip)
		for view in [0, 1, 2]:
			preview.set_view(view)
			for frame in range(20): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/visual_rebuild/evidence/normal-stance/" + clip + "-" + str(view) + ".png")
		var blade: PackedVector3Array = preview.actor.blade_segment()
		if clip == "idle":
			assert(blade[1].y < blade[0].y, "Normal stance must lower the blade tip")
			assert(blade[0].y < 1.6, "Normal sword hand must stay near hip height")
		else:
			assert(blade[0].y > 1.9, "Guard must retain its raised weapon position")
		print(clip," blade: ",blade)
	preview.queue_free()
	await process_frame
	quit()
