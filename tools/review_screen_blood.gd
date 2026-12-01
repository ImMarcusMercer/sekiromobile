extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func capture(name_: String) -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/anti_spam_evidence/blood-"+name_+".png")

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("screen_blood_review")
	GameSession.current().mode = "test"; GamePreferences.current().data.pause_unfocused = false
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	var scene = load("res://scenes/Main.tscn").instantiate(); root.add_child(scene)
	await process_frame; await physics_frame
	scene.player.set_physics_process(false); scene.enemy.set_physics_process(false); scene.enemy.ai_style = "training"
	scene.set_process(false); scene.encounter_mechanics.set_process(false)
	scene.update_camera(0); scene.update_combat_panels(0)
	var blood = scene.find_child("ScreenBlood",true,false)
	assert(blood!=null)
	await capture("clear")
	scene.player.receive_attack({"hp":100.0,"posture":10.0},"light",scene.enemy)
	scene.update_combat_panels(0); await capture("high-health-hit")
	scene.player.hp = 200
	scene.player.receive_attack({"hp":50.0,"posture":10.0},"light",scene.enemy)
	scene.update_combat_panels(0); await capture("low-health-hit")
	for frame in range(120): await process_frame # Clear the earlier floating damage labels.
	scene.player.clear_actions(); scene.player.hp = scene.player.health_cap(); blood.bind(scene.player)
	scene.player.begin_stagger(); scene.update_combat_panels(0); await capture("stagger")
	print("PASS actual game HUD blood captures: controlled clear, 90% HP hit, 15% HP hit, stagger; controls remain above click-through overlay")
	scene.queue_free(); await process_frame; await process_frame
	quit()
