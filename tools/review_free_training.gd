extends SceneTree

const OUT := "res://docs/free_training_evidence/"

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle(frames := 12) -> void:
	for frame in range(frames): await process_frame

func capture(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name_+".png")

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("free_training_review")
	root.get_node("CombatSound").effects_enabled = false
	DirAccess.make_dir_recursive_absolute(OUT)
	root.content_scale_size = Vector2i(1280,720); root.size = Vector2i(1280,720)
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu)
	await settle(); menu.show_dev_mode(); await settle()
	for child in menu.menu_column.get_children(): assert(not child is ScrollContainer,"Dev page must have a single content scroll")
	await capture("dev-mode")
	var last: Button = menu.menu_column.get_child(menu.menu_column.get_child_count()-1)
	last.grab_focus(); await settle()
	assert(menu.menu_scroll.get_global_rect().encloses(last.get_global_rect()),"Bosses and Back must remain reachable")
	await capture("dev-mode-bottom")
	root.size = Vector2i(960,540); await settle(); menu.show_dev_mode(); await settle(); await capture("dev-mode-small")
	menu.queue_free(); await settle(3)
	root.size = Vector2i(1280,720)
	var session := GameSession.current(); session.mode = "sandbox"; session.arena_index = 2
	session.sandbox_config.player = "samurai"; session.sandbox_config.opponent = "dusk_father"
	var scene = load("res://scenes/FreeTraining.tscn").instantiate(); root.add_child(scene)
	await settle(25); await capture("training-tools")
	scene.set_sandbox_open(false)
	for frame in range(60): await physics_frame
	await capture("training-court")
	for child in scene.get_children():
		if child is CanvasLayer: child.hide()
	scene.enemy.hide()
	var player: Fighter = scene.player
	for pose in ["idle","guard","walk"]:
		# Drive the actor directly during capture; the normal match input loop
		# would replace this test axis with the untouched keyboard/joystick.
		scene.set_process(false)
		player.move_axis = Vector2.ZERO
		if pose == "guard": player.begin_guard()
		if pose == "walk": player.end_guard(); player.move_axis = Vector2(0,-.4)
		for frame in range(40): await physics_frame
		if pose == "walk": assert(Vector2(player.velocity.x,player.velocity.z).length() > .4)
		scene.camera.global_position = player.global_position+Vector3(-4,2.4,3)
		scene.camera.look_at(player.global_position+Vector3(0,1.3,0))
		await settle(3); await capture("hip-sheath-"+pose)
		scene.set_process(true)
	print("PASS rendered training review: responsive single-scroll Dev page, reachable list, native Samurai hip carry in idle/guard/walk and sandbox tools")
	quit()
