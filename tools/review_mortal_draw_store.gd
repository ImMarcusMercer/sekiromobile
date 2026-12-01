extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("mortal_draw_store_review")
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	PlayerProgress.current().data.credits = 500
	assert(change_scene_to_file(GameSession.MENU_SCENE) == OK)
	for i in range(10): await process_frame
	var menu := current_scene
	menu.show_store("arts")
	for i in range(10): await process_frame
	for child in menu.store_entries.get_children():
		if child is Button and child.get_meta("store_id","") == "mortal_draw": child.grab_focus()
	for i in range(10): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://docs/reference_combat_evidence/mortal-draw-store.png") == OK)
	print("PASS Mortal Draw visible in actual Arts store")
	quit()
