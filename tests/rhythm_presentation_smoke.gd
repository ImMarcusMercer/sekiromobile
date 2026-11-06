extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	call_deferred("check")

func capture(name_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-rhythm-" + name_ + ".png")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	var prefs := GamePreferences.current()
	var old_path := prefs.save_path
	var old_data := prefs.data.duplicate(true)
	prefs.save_path = "user://rhythm_settings_%d.cfg" % OS.get_process_id()
	var defaults := prefs.defaults()
	defaults.pause_unfocused = false
	assert(defaults.enable_sound and prefs.commit(defaults) == OK)
	var music := ThemeAudio.current()
	var old_enabled := music.enabled
	music.enabled = true
	music.set_context("menu")
	assert(music.player.playing and music.current_path.ends_with("main_theme.ogg"))
	assert(music.player.stream.get_length() > 70)
	var bus := AudioServer.get_bus_index("Music")
	var capture_effect := AudioEffectCapture.new()
	AudioServer.add_bus_effect(bus, capture_effect)
	var effect_index := AudioServer.get_bus_effect_count(bus) - 1
	music.player.seek(10)
	await create_timer(0.2).timeout
	var audio := capture_effect.get_buffer(capture_effect.get_frames_available())
	var peak := 0.0
	for sample in audio: peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	assert(peak > 0.0001)
	assert(prefs.set_option("enable_sound", false) == OK)
	assert(not music.player.playing and AudioServer.is_bus_mute(bus) and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	assert(prefs.set_option("enable_sound", true) == OK)
	assert(music.player.playing and not AudioServer.is_bus_mute(bus))
	assert(prefs.set_option("enable_sound", false) == OK)
	AudioServer.remove_bus_effect(bus, effect_index)
	var session := GameSession.current()
	session.mode = "test"
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	var player: Fighter = scene.player
	var enemy: Fighter = scene.enemy
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	await physics_frame
	await process_frame
	assert(player.scale.is_equal_approx(Vector3.ONE * 1.15))
	assert(player.base_character.skeleton.get_bone_count() == 65)
	assert(player.base_character.pose_driver.active)
	assert(player.base_character.skeleton.find_children("*", "MeshInstance3D", true, false).size() >= 3)
	player.position = Vector3(0, 0.1, 0)
	enemy.position = Vector3(0, 0.1, -2)
	player.visual.rotation.y = 0
	enemy.visual.rotation.y = PI
	enemy.ai_clock = 0
	enemy.think(0)
	assert(not enemy.guarding and enemy.ai_opening_left > 0)
	assert(is_equal_approx(enemy.ai_defense_left, 0.34 * 0.55 / 0.45))
	var defense_frames := 0
	var attacking_frames := 0
	for frame in range(3000):
		if enemy.attack_left > 0: attacking_frames += 1
		elif enemy.guarding: defense_frames += 1
		enemy._physics_process(1.0 / 120)
		if enemy.attack_serial >= 4 and enemy.attack_left <= 0: break
	var defense_share := float(defense_frames) / (defense_frames + attacking_frames)
	assert(defense_share > 0.48 and defense_share < 0.61, "Defense share %s" % defense_share)
	var motions := []
	for style in EnemyBrain.BOSSES:
		enemy.ai_style = style
		enemy.ai_defense_left = 1
		enemy.journal.elapsed = 0.7
		var movement := EnemyBrain.footwork(enemy, Vector3(0, 0, 2), 2)
		assert(movement.length() > 0.01)
		if not motions.has(movement): motions.append(movement)
	assert(motions.size() >= 7)
	player.reset_for_practice()
	player.begin_guard()
	player.deflect_left = 0
	player.rng.seed = 51
	var random := RandomNumberGenerator.new()
	random.seed = 51
	var expected := 100.0 * random.randf_range(0.9, 1.1) * 0.35
	assert(player.receive_attack({"hp": 100.0, "posture": 100.0}) == "BLOCK")
	assert(is_equal_approx(player.posture, expected) and player.hp == 1000)
	for kind in ["thrust", "spin", "sweep", "grab", "art_gale"]:
		player.reset_for_practice()
		player.position = Vector3(0, 0.1, 0)
		enemy.position = Vector3(0, 0.1, -2)
		player.move_axis = Vector2.RIGHT
		player.receive_attack({"hp": 20.0, "posture": 10.0}, kind, enemy)
		assert(is_equal_approx(player.special_hit_left, 0.2 if kind == "sweep" else 0.3))
		assert(not player.start_dash() and not player.request_jump() and not player.journal.can_act(player))
		player._physics_process(0.15)
		player._physics_process(0.04 if kind == "sweep" else 0.14)
		assert(is_zero_approx(player.position.x))
		player._physics_process(0.02)
		assert(player.position.x > 0 and player.start_dash())
	player.reset_for_practice()
	player.begin_guard()
	assert(player.receive_attack({"hp": 20.0, "posture": 10.0}, "thrust", enemy) == "DEFLECT")
	assert(player.special_hit_left == 0)
	player.reset_for_practice()
	enemy.reset_for_practice()
	enemy.ai_style = "balanced"
	player.position = Vector3(0, 0.1, 0)
	enemy.position = Vector3(8, 0.1, -8)
	player.visual.rotation.y = 0
	await physics_frame
	await physics_frame
	player.start_attack("thrust")
	var maximum_speed := 0.0
	for frame in range(50):
		player._physics_process(1.0 / 60)
		maximum_speed = maxf(maximum_speed, Vector2(player.velocity.x, player.velocity.z).length())
	assert(is_equal_approx(maximum_speed, CombatRules.DASH_SPEED * 2.5))
	assert(absf(player.position.z + CombatRules.THRUST_LUNGE_SPEED * CombatRules.DASH_DURATION) < 0.2, "Thrust ended at %s" % player.position)
	player.reset_for_practice()
	enemy.reset_for_practice()
	player.position = Vector3(0, 0.1, 0)
	enemy.position = Vector3(0, 0.1, -2)
	player.visual.rotation.y = 0
	enemy.visual.rotation.y = PI
	enemy.posture = enemy.max_posture
	enemy.begin_stagger()
	assert(enemy.deathblow_available() and enemy.stagger_left == 3)
	for frame in range(30): enemy.anim_player.advance(1.0 / 60)
	assert((enemy.visual.get_node("UpperBody") as Node3D).position.y < 0.6)
	assert((enemy.visual.get_node("LeftTrouser") as Node3D).rotation.x < -1)
	scene.update_camera(0)
	scene.update_peril_warning(0)
	scene.update_combat_panels(0)
	scene.update_skill_controls()
	scene.update_deathblow_marker()
	assert(scene.deathblow_marker.visible and absf(scene.deathblow_roll) > 0.05)
	await capture("kneel")
	enemy._physics_process(2.99)
	assert(enemy.deathblow_available())
	enemy._physics_process(0.02)
	assert(not enemy.deathblow_available() and enemy.posture == 600)
	scene.update_deathblow_marker()
	assert(not scene.deathblow_marker.visible and not scene.try_posture_execution())
	enemy.begin_stagger()
	assert(scene.try_posture_execution())
	await create_timer(0.95).timeout
	await capture("finisher")
	await create_timer(1.7).timeout
	assert(enemy.hearts == 2 and not enemy.combat_locked and is_zero_approx(enemy.visual.rotation.x))
	for frame in range(10): enemy.anim_player.advance(1.0 / 60)
	assert((enemy.visual.get_node("LeftTrouser") as Node3D).rotation.is_equal_approx(Vector3.ZERO))
	scene.queue_free()
	await process_frame
	for suffix in ["", ".tmp"]:
		if FileAccess.file_exists(prefs.save_path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs.save_path + suffix))
	prefs.save_path = old_path
	prefs.data = old_data
	prefs.apply_audio()
	music.player.stop()
	music.enabled = old_enabled
	print("PASS: music output/toggle/default, rigged larger base models, 55/45 defensive/offensive rhythm with openings, boss footwork, 35% block posture, 0.2s sweep / 0.3s other special hit lock, 2.5x dash thrust, red marker/camera/kneel, exact 3s expiry to 75% posture and finisher recovery")
	quit()
