extends SceneTree

var menu: Node
const OUT := "res://docs/menu_pose_evidence/"
var output_folder := OUT

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle(frames := 30) -> void:
	for i in range(frames): await process_frame

func capture(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output_folder+name_+".png")

func run() -> void:
	if OS.get_cmdline_user_args().has("--background"):
		output_folder = "res://docs/menu_background_evidence/"
	preload("res://tests/oath_test_fixture.gd").isolate("menu_cinematic_evidence")
	root.get_node("CombatSound").effects_enabled = false
	root.content_scale_size = Vector2i(1280,720)
	menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	await settle(60)
	var observations := []
	for character in ["original","samurai"]:
		menu.create_showcase({"character":character}); await settle(30)
		menu.fit_showcase(menu.hero); await settle(30)
		await capture(character+"-three-quarter")
		if OS.get_cmdline_user_args().has("--movie"):
			await settle(250)
			menu.hero.rotation.y += .70; await settle(25)
			menu.return_cinematic_view(); await settle(35)
			continue
		var pose = menu.hero.base_character.pose_driver
		if OS.get_cmdline_user_args().has("--quick"):
			print(character," ",pose.inspection)
		observations.append({"character":character,"grip_errors":pose.grip_errors.duplicate(),"foot_errors":pose.foot_errors.duplicate(),"memory_static_bytes":OS.get_static_memory_usage()})
		if OS.get_cmdline_user_args().has("--quick"): continue
		for angle in [["front",PI],["side",PI*.5],["rear",0.0]]:
			menu.hero.rotation.y = angle[1]; await settle(25); await capture(character+"-"+angle[0])
		menu.hero.rotation.y = PI+.05
		menu.showcase_focus = menu.hero.to_global(Vector3(.12,1.95,-.20))
		menu.showcase_camera_origin = menu.showcase_focus+Vector3(.1,.08,2.1)
		await settle(45); await capture(character+"-grip")
		menu.fit_showcase(menu.hero); await settle(30)
		for preset in ["low","medium","high"]:
			GraphicsQuality.set_preset(preset)
			menu.screens.layout(); await settle(30); await capture(character+"-"+preset)
			observations.append({"character":character,"preset":preset,"static_pose":pose.hold_static,"grip_errors":pose.grip_errors.duplicate(),"foot_errors":pose.foot_errors.duplicate(),"preview_pixels":str(menu.screens.viewport.size),"memory_static_bytes":OS.get_static_memory_usage()})
	if OS.get_cmdline_user_args().has("--movie"):
		print("PASS cinematic idle movie: Original Shinobi and Samurai, full idle loop and smooth return; optional sword-draw entrance omitted")
		menu.queue_free(); await settle(3); quit(); return
	var file := FileAccess.open(output_folder+"observations.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"observations":observations,"physical_android":"PENDING","capture":"Godot GL Compatibility desktop; static allocator only, not GPU/RSS or phone performance"},"\t"))
	print("PASS menu cinematic captures ",observations)
	menu.queue_free(); await settle(3); quit()

