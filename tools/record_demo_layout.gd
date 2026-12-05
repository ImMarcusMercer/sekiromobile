extends SceneTree

func _initialize() -> void: run.call_deferred()

func settle() -> void:
	for i in range(12): await process_frame

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("demo_layout")
	root.content_scale_size = Vector2i(1280,720)
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	var checks := []
	for dimensions in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1600,900),Vector2i(1920,1200),Vector2i(2400,1080),Vector2i(2340,1080)]:
		root.size = dimensions; await settle(); menu.screens.open("demo"); await settle()
		var bounds := root.get_visible_rect()
		for control in menu.screens.content.find_children("*","Button",true,false):
			assert(bounds.encloses(control.get_global_rect()))
		assert(bounds.encloses(menu.screens.shell.get_node("Layout/Footer").get_global_rect()))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/tutorial_demo_evidence/demo-%dx%d.png" % [dimensions.x,dimensions.y])
		checks.append({"resolution":str(dimensions),"passed":true})
	var file := FileAccess.open("res://docs/tutorial_demo_evidence/demo-layouts.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(checks,"\t"))
	print("PASS six graphical public Demo Mode layouts")
	menu.queue_free(); await process_frame; quit()
