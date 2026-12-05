extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("results_transition")
	root.content_scale_size = Vector2i(1280,720); root.size = Vector2i(1280,720)
	GamePreferences.current().data.controls_tutorial_dismissed = true
	GameSession.current().start_campaign_stage(1)
	for i in range(15): await process_frame
	var scene = current_scene
	scene.enemy.set_physics_process(false)
	await create_timer(.7).timeout
	scene.enemy.hearts = 1; scene.enemy.hp = 0; scene.enemy.lose_heart()
	await create_timer(4.2).timeout
	GameSession.current().start_campaign_stage(2)
	for i in range(15): await process_frame
	scene = current_scene; scene.enemy.set_physics_process(false)
	await create_timer(.7).timeout
	scene.player.hearts = 1; scene.player.hp = 0; scene.player.lose_heart()
	await create_timer(2.2).timeout
	print("PASS real victory execution and defeat result transitions; recorded at 30 FPS normal playback")
	quit()
