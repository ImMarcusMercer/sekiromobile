extends SceneTree

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): quit(1))
	call_deferred("check")

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-base-" + label + ".png")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
	var arena = load("res://scenes/Main.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.encounter_mechanics.set_process(false)
	var player: Fighter = arena.player
	var enemy: Fighter = arena.enemy
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	# Exercise both reusable body scenes, without replacing the player's save.
	var female := Fighter.new()
	female.character_variant = "female"
	female.position = Vector3(-2, 0.1, 0)
	arena.add_child(female)
	female.set_physics_process(false)
	player.position = Vector3(0, 0.1, 1)
	enemy.position = Vector3(2, 0.1, -1)
	for fighter in [player, enemy, female]:
		assert(fighter.base_character.skeleton.get_bone_count() == 65)
		assert(fighter.base_character.get_node("Clothing").get_child_count() == 1)
		assert(fighter.base_character.garments.skin != null)
		assert(fighter.base_character.garments.get_node(fighter.base_character.garments.skeleton) == fighter.base_character.skeleton)
		assert(fighter.katana_model.get_parent().get_parent() is BoneAttachment3D)
		assert(fighter.base_character.skeleton.get_node("ScabbardBack/BackScabbard") != null)
		assert(fighter.base_character.skeleton.find_children("*", "MeshInstance3D", true, false).any(func(mesh): return mesh.skin != null))
	await create_timer(0.25).timeout
	await capture("idle")
	var previous: Transform3D = player.base_character.pose_driver.last_pose.hand_r
	for clip in ["walk", "guard_walk", "light", "cross_cut", "rising_cut", "overhead_cut", "double_cut", "heavy", "block", "dash", "thrust", "jump", "heal", "deathblow"]:
		assert(player.anim_player.has_animation(clip))
		# Locomotion amplitude follows velocity even in static pose inspection.
		player.velocity = Vector3(0, 0, -Fighter.MOVE_SPEED) if clip in ["walk", "guard_walk"] else Vector3.ZERO
		player.anim_player.play(clip)
		player.anim_player.advance(player.anim_player.get_animation(clip).length * 0.45)
		player.anim_player.pause()
		await create_timer(0.15).timeout
		if DisplayServer.get_name() != "headless":
			for frame in range(8): await process_frame
		# Rendered frames can take longer than the pose driver's capped step.
		# Wait for the guard blend itself instead of assuming a timer supplied
		# enough skeleton evaluations on every renderer/device.
		if clip in ["block", "guard_walk"]:
			for frame in range(30):
				if player.base_character.pose_driver.guard_blend > 0.8: break
				await process_frame
		var pose: Transform3D = player.base_character.pose_driver.last_pose.hand_r
		assert(pose.origin.is_finite() and pose.basis.is_finite())
		assert(not pose.is_equal_approx(previous))
		var bones := player.base_character.pose_driver.last_pose
		if clip == "walk":
			assert(absf(bones.foot_l.origin.y - bones.foot_r.origin.y) > 0.015, "Walking must lift one foot")
		if clip in ["block", "guard_walk"]:
			assert(player.base_character.pose_driver.guard_blend > 0.8)
			assert(bones.hand_r.origin.z > 0.15, "Guard must hold the sword in front of the chest")
			assert(bones.hand_r.origin.distance_to(bones.hand_l.origin) < 0.4, "Guard uses both hands")
			var guard_blade := (player.visual.global_basis.inverse()*player.katana_model.global_basis.x).normalized()
			assert(guard_blade.y > .25 and guard_blade.y < .75,"Guard blade must rise diagonally across the face")
			assert(guard_blade.x*player.base_character.pose_driver.guard_side < -.4,"Guard blade must point opposite the blocking side")
		if clip == "dash":
			assert(bones.foot_l.origin.distance_to(bones.foot_r.origin) > 0.3, "Dash must extend the legs")
		previous = pose
		await capture(clip)
		if clip == "block":
			player.visual.rotation.y = PI
			await create_timer(0.12).timeout
			await capture("guard-front")
			player.visual.rotation.y = 0
	enemy.anim_player.play("stagger")
	enemy.anim_player.advance(0.5)
	enemy.anim_player.pause()
	await process_frame
	await process_frame
	assert(enemy.base_character.pose_driver.last_pose.pelvis.origin.y < 0.8)
	await capture("kneel")
	arena.queue_free()
	await process_frame
	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	await create_timer(0.3).timeout
	await capture("menu")
	menu.show_supplies()
	await create_timer(0.25).timeout
	await capture("supplies")
	menu.show_equipment()
	await create_timer(0.25).timeout
	await capture("equipment")
	menu.queue_free()
	await process_frame
	print("PASS: male/female skinned bases, combat pose deformation, kneeling, menu pose, bone-mounted katana/scabbard and independent clothing mount")
	quit()
