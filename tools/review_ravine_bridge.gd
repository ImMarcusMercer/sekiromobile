extends SceneTree

const OUT := "res://docs/ravine_bridge_evidence/"
var after := false
var record := false
var benchmark := false
var preset := "high"

func _initialize() -> void:
	ArenaBuilder.use_map_upgrade = false # Historical V1 evidence; current pass uses review_maps.gd.
	ArenaBuilder.use_edge_safety = false
	after = "--after" in OS.get_cmdline_user_args()
	record = "--record" in OS.get_cmdline_user_args()
	benchmark = "--benchmark" in OS.get_cmdline_user_args()
	if "--low" in OS.get_cmdline_user_args(): preset = "low"
	elif "--medium" in OS.get_cmdline_user_args(): preset = "medium"
	ArenaBuilder.use_ravine_upgrade = after
	create_timer(240).timeout.connect(func(): quit(1))
	run.call_deferred()

func capture(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+("after-" if after else "before-")+(preset+"-" if preset != "high" else "")+name_+".png")

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("ravine_bridge_review")
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	GamePreferences.current().data.merge(GraphicsQuality.PRESETS[preset],true)
	GamePreferences.current().data.graphics_preset = preset
	root.get_node("Graphics").apply() if root.has_node("Graphics") else null
	var session := GameSession.current(); session.mode = "reflection"; session.boss_id = "bridge_guardian"; session.dev_boss_test = true
	var scene = load("res://scenes/bosses/bridge_guardian.tscn").instantiate()
	root.add_child(scene)
	for frame in range(4): await physics_frame
	scene.player.set_physics_process(false); scene.enemy.set_physics_process(false); scene.set_process(false)
	for frame in range(12): await process_frame
	DirAccess.make_dir_recursive_absolute(OUT)
	await capture("gameplay")
	for child in scene.get_children():
		if child is CanvasLayer: child.hide()
	for entry in [
		["wide",Vector3(19,12,24),Vector3(0,-2,0)],
		["ravine",Vector3(0,-3,24),Vector3(0,-10,0)],
		["gate",Vector3(5,3,-8),Vector3(0,3,-20)],
		["timber",Vector3(4.4,2.4,3),Vector3(5.1,.8,-2)],
		["reverse",Vector3(-2,4,-5),Vector3(1,2,20)]]:
		scene.camera.position = entry[1]; scene.camera.look_at(entry[2])
		for frame in range(8): await process_frame
		await capture(entry[0])
	if benchmark:
		scene.update_camera(0)
		Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
		for frame in range(120): await process_frame
		var times := []; var cpu := []; var gpu := []; var previous := Time.get_ticks_usec()
		for frame in range(480):
			await process_frame
			var now := Time.get_ticks_usec(); times.append((now-previous)/1000.0); previous = now
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		times.sort()
		var report := {"scope":"Desktop real wall-clock render test; stationary actors, fixed gameplay camera; 120 warmup + 480 sampled frames; other desktop apps may share GPU. Not an Android or combat benchmark.","viewport":"1280x720","preset":"high","renderer":RenderingServer.get_video_adapter_name(),"frame_ms_p50":times[240],"frame_ms_p99":times[475],"average_frame_ms":average(times),"average_render_cpu_ms":average(cpu),"average_render_gpu_ms":average(gpu),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)}
		var file := FileAccess.open(OUT+("after-" if after else "before-")+"desktop-render.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"\t"));file.close()
	if record:
		for child in scene.get_children():
			if child is CanvasLayer: child.show()
		scene.set_process(true); scene.player.set_physics_process(true); scene.enemy.set_physics_process(true)
		scene.player.training_invulnerable = true; scene.enemy.training_invulnerable = true
		scene.player.rng.seed = 831; scene.enemy.rng.seed = 832
		var player_attacks := {}; var enemy_attacks := {}; var distance := 0.0; var previous_position: Vector3 = scene.player.position
		for frame in range(1200):
			await physics_frame
			distance += previous_position.distance_to(scene.player.position); previous_position = scene.player.position
			if scene.player.attack_left > 0: player_attacks[scene.player.attack_kind] = true
			if scene.enemy.attack_left > 0: enemy_attacks[scene.enemy.attack_kind] = true
			var incoming: bool = scene.enemy.attack_left > 0 and scene.enemy.attack_impact_left > 0 and scene.enemy.attack_impact_left < .14
			if incoming:
				if CombatRules.warning_type(scene.enemy.attack_kind) == "SWEEP": scene.player.request_jump()
				elif CombatRules.warning_type(scene.enemy.attack_kind) == "THRUST": scene.player.start_dash()
				else: scene.set_guard_source("review",true)
			elif scene.enemy.attack_left <= 0 or scene.enemy.attack_impact_left < -.08: scene.set_guard_source("review",false)
			if frame%100 == 40 and not incoming: scene.player.command("heavy")
			scene.joystick.value = Vector2(sin(frame*.025)*.28,cos(frame*.017)*.15)
			if frame == 700: scene.toggle_lock_on()
			if frame > 700: scene.orbit_camera(Vector2(.65,0))
			if scene.game_over: break
		var file := FileAccess.open(OUT+"combat-recording.json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"scope":"20 seconds of normal-speed fixed 60Hz gameplay after a short camera-view prelude; silent MovieWriter recording, not real-time FPS evidence. Training invulnerability keeps the review active; normal timing/AI/damage rules remain intact.","player_attacks":player_attacks.keys(),"enemy_attacks":enemy_attacks.keys(),"player_movement_m":distance,"perfect_deflects":scene.perfect_deflects,"counters":scene.successful_counters,"free_camera":"Orbit after frame 700","fingerprint":NetworkManager.fingerprint()},"\t"));file.close()
	print("PASS actual bridge review / after=",after," recorded=",record)
	scene.queue_free()
	await process_frame
	await process_frame
	quit()

func average(values: Array) -> float:
	var sum := 0.0
	for value in values: sum += float(value)
	return sum/maxi(1,values.size())
