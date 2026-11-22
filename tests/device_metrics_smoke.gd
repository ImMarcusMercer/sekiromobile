extends SceneTree
func _initialize() -> void: call_deferred("check")
func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("device_metrics")
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(1280,720)
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	var metrics := preload("res://scripts/boss_models/device_metrics.gd").new()
	metrics.log_path = "user://isshin_test_metrics.jsonl"
	scene.add_child(metrics)
	metrics.setup(scene)
	await create_timer(1.2).timeout
	assert(metrics.label.get_global_rect().position.x >= 0)
	assert(metrics.label.get_global_rect().end.x <= root.size.x)
	assert("FPS" in metrics.label.text)
	assert(FileAccess.file_exists(metrics.log_path))
	scene.queue_free()
	await process_frame
	CombatAudio.stop_effects()
	await create_timer(.12).timeout
	print("PASS phone metrics label visible and isolated log written; no phone performance claim")
	quit()
