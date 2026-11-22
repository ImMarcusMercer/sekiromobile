extends SceneTree

# Actual normal-physics boss combat, same initial seed/camera for both art paths.
# Saves a short frame sequence suitable for an HTML player or animated WebP.
const OUTPUT := "res://docs/visual_rebuild/evidence/"

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	call_deferred("review")

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("visual_rebuild")
	root.size = Vector2i(1280, 720)
	GamePreferences.current().data.pause_unfocused = false
	GamePreferences.current().data.controls_tutorial_dismissed = true
	var session := GameSession.current()
	var reports: Array = []
	for candidate in [false, true]:
		seed(54819)
		session.mode = "reflection"
		session.boss_id = "last_oath"
		session.dev_boss_test = true
		session.dev_art_candidates = candidate
		var label := "candidate" if candidate else "baseline"
		var directory := OUTPUT + label + "-combat/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
		var scene = load("res://scenes/bosses/last_oath.tscn").instantiate()
		root.add_child(scene)
		assert(scene.dev_art_review_enabled() == candidate)
		assert((scene.player.base_character.find_child("IronReedTravelCoat", true, false) != null) == candidate)
		scene.player.position = Vector3(0, 0.2, 1.0)
		scene.enemy.position = Vector3(0, 0.2, -1.0)
		var frames: Array = []
		var elapsed := 0.0
		var previous := Time.get_ticks_usec()
		var next_capture := 0.0
		var frame_index := 0
		while elapsed < 8.0:
			await process_frame
			var now := Time.get_ticks_usec()
			var delta := float(now - previous) / 1000000.0
			previous = now
			elapsed += delta
			frames.append(delta * 1000.0)
			# Real guard commands; no enlarged deflect window or synthetic contacts.
			if fmod(elapsed, 0.55) < 0.18: scene.player.begin_guard()
			else: scene.player.end_guard()
			if elapsed >= next_capture:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(directory + "%03d.png" % frame_index)
				next_capture += 0.1
				frame_index += 1
		frames.sort()
		reports.append({"art": label, "duration_seconds": elapsed, "recorded_frames": frame_index,
			"median_frame_ms": frames[frames.size()/2], "p95_frame_ms": frames[mini(frames.size()-1, int(frames.size()*.95))],
			"draw_calls_last_frame": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitives_last_frame": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			"static_memory_bytes": Performance.get_monitor(Performance.MEMORY_STATIC),
			"player_hp": scene.player.hp, "boss_hp": scene.enemy.hp,
			"boss_hearts": scene.enemy.hearts})
		scene.queue_free()
		await process_frame
		await process_frame
	var file := FileAccess.open("res://docs/visual_rebuild/combat_review.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"scope": "Desktop actual boss combat with frame readback/PNG capture overhead; not Android benchmarking or isolated GPU timing",
		"device": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
		"viewport": "1280x720", "fps_cap": Engine.max_fps, "runs": reports}, "\t"))
	file.close()
	print("PASS visual rebuild: baseline/candidate actual combat frame sequences and scoped desktop telemetry")
	quit()
