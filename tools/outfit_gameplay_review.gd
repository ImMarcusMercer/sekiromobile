extends SceneTree

# Capture the actual Main scene with its HUD, arenas, camera and Fighter.
# Candidate injection happens before Fighter._ready; normal gameplay is unchanged.
var candidate := false
var output := "res://docs/art_overhaul/evidence/"

func _initialize() -> void:
	node_added.connect(func(node: Node):
		if candidate and node is Fighter and node.is_player:
			node.set_meta("preview_iron_reed_armor", true)
			node.set_meta("preview_iron_reed_coat", true))
	call_deferred("review")

func review() -> void:
	root.size = Vector2i(1280, 720)
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GameSession.current().mode = "test"
	GamePreferences.current().data.pause_unfocused = false
	var measurements := []
	for enabled in [false, true]:
		candidate = enabled
		var match_scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(match_scene)
		match_scene.set_process(false)
		match_scene.encounter_mechanics.set_process(false)
		match_scene.player.set_physics_process(false)
		match_scene.enemy.set_physics_process(false)
		assert((match_scene.player.base_character.find_child("IronReedTravelCoat", true, false) != null) == enabled)
		for arena_index in range(3):
			match_scene.arena_index = arena_index
			match_scene.arena_label.text = ["EMBER ROOFTOP", "WINDSWEPT REED FIELD", "CELESTIAL COURT"][arena_index]
			match_scene.arena.build(arena_index)
			await create_timer(.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output + ("candidate" if enabled else "baseline") + "-arena-" + str(arena_index) + ".png")
			if arena_index == 0:
				var samples: Array[float] = []
				var previous := Time.get_ticks_usec()
				for frame in range(60):
					await process_frame
					var current := Time.get_ticks_usec()
					samples.append((current - previous) / 1000.0)
					previous = current
				samples.sort()
				measurements.append({"candidate": enabled, "samples": samples.size(), "median_frame_ms": samples[30],
					"p95_frame_ms": samples[56], "draw_calls_last_frame": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					"primitives_last_frame": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
					"fps_cap": Engine.max_fps, "render_scale": root.scaling_3d_scale})
		match_scene.queue_free()
		await process_frame
		await RenderingServer.frame_post_draw
	var report := {"scope": "Desktop static Main scene, two frozen fighters; not Android or active combat profiling",
		"renderer": RenderingServer.get_current_rendering_method(), "device": RenderingServer.get_video_adapter_name(),
		"viewport": "1280x720", "vsync": DisplayServer.window_get_vsync_mode(), "measurements": measurements}
	var file := FileAccess.open("res://docs/art_overhaul/desktop_preview_measurements.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	await create_timer(.25).timeout
	print("PASS: baseline and candidate Main scene captures, three arenas; desktop static measurements saved")
	quit()
