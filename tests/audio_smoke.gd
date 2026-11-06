# Run: godot --headless --path . --script res://tests/audio_smoke.gd
extends SceneTree

var cues: Array[String] = []
var paths: Array[String] = []

func _initialize() -> void:
	create_timer(15).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.enemy.set_physics_process(false)
	var audio = root.get_node("CombatSound")
	audio.cue_played.connect(func(cue: String, stream: AudioStream):
		cues.append(cue)
		paths.append(stream.resource_path)
	)
	var bus := AudioServer.get_bus_index("SFX")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	var capture_index := AudioServer.get_bus_effect_count(bus)
	AudioServer.add_bus_effect(bus, capture)
	await process_frame
	scene.player.position = Vector3(0, 0.1, 0)
	scene.enemy.position = Vector3(0, 0.1, -2)
	scene.player.visual.rotation.y = 0
	scene.enemy.visual.rotation.y = PI
	scene.player.start_attack("light")
	await create_timer(0.4).timeout
	assert("slash" in cues and "hit" in cues)
	assert(scene.enemy.hp < CombatRules.MAX_HP)
	# Validate nonzero audio at the actual effects bus, not just method calls.
	var frames := capture.get_buffer(capture.get_frames_available())
	var peak := 0.0
	for frame in frames: peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	assert(peak > 0.0001, "The SFX bus produced no audio")
	assert(peak < 0.9, "The SFX mix exceeded the limiter ceiling")
	audio.stop_all()
	scene.player.reset_for_practice()
	scene.player.start_dash(Vector2.RIGHT)
	assert("dash" in cues)
	scene.player.reset_for_practice()
	scene.player.begin_guard()
	scene.player.receive_attack({"hp": 20.0, "posture": 20.0})
	assert("deflect" in cues)
	scene.player.deflect_left = 0.0
	scene.player.receive_attack({"hp": 20.0, "posture": 20.0})
	assert("block" in cues)
	scene.player.reset_for_practice()
	scene.enemy.reset_for_practice()
	scene.player.start_dash()
	scene.enemy.start_attack("thrust")
	scene.enemy.resolve_attack()
	assert("mikiri" in cues and "perilous_warning" in cues)
	scene.player.reset_for_practice()
	scene.player.begin_stagger()
	assert("stagger" in cues)
	scene.player.reset_for_practice()
	scene.enemy.reset_for_practice()
	scene.enemy.hearts = 1
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.player)
	assert(not "deathblow" in cues)
	await create_timer(1.05).timeout
	assert("deathblow" in cues)
	for path in paths:
		assert(path.begins_with("res://assets/sounds/sfx/") and path.ends_with(".wav"))
	scene.switch_arena()
	for voice in audio.voices: assert(not voice.playing)
	# Voice count is bounded even when events arrive faster than samples finish.
	for i in range(30):
		audio.last_played.clear()
		audio.play_sfx("deflect")
	assert(audio.voices.size() == audio.VOICE_LIMIT)
	audio.stop_all()
	AudioServer.remove_bus_effect(bus, capture_index)
	print("PASS: combat event audio, nonzero SFX bus (peak %.4f), finisher timing, effects-only paths, reset cleanup, bounded voices" % peak)
	scene.queue_free()
	await process_frame
	# Allow the audio mixer to release stopped playback buffers before process exit.
	await create_timer(0.12).timeout
	quit()
