extends SceneTree

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	check.call_deferred()

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("free_training")
	root.get_node("CombatSound").effects_enabled = false
	var session := GameSession.current()
	var profile := JSON.stringify(PlayerProgress.current().data)
	var memories := session.unlocked_bosses.duplicate()
	var fingerprint := NetworkManager.fingerprint()
	session.mode = "sandbox"; session.prepare_attempt()
	assert(not session.permits_rewards() and not session.uses_persistent_inventory())
	assert(session.art_slots == session.sandbox_config.arts)
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var shape := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(100,1,100); shape.shape = box; floor_.add_child(shape); root.add_child(floor_)
	var ids := []
	for entry in SandboxCatalog.entries():
		assert(not entry.id.contains("black_wolf"))
		var actor := SandboxCatalog.create(entry.id,true,root)
		actor.set_physics_process(false)
		assert(actor.is_player and not actor.use_profile_character)
		actor.move_axis = Vector2(0,-1)
		for tick in range(4): actor.simulate_step(1.0/60)
		assert(actor.velocity.z < 0,"Player must control "+str(entry.id))
		actor.clear_actions(); actor.start_attack("light")
		assert(actor.attack_left > 0)
		actor.base_character.pose_driver.apply_pose()
		if entry.id == "samurai":
			var adapter = actor.base_character.get_node("SamuraiSecondBase")
			var socket := actor.arsenal.hip_saya.get_parent() as BoneAttachment3D
			assert(socket.get_parent() == adapter.target,"Hip sheath must follow the visible Samurai pelvis")
			assert(socket.bone_name == adapter.target.get_bone_name(adapter.find("HIP_")))
		ids.append(entry.id)
		actor.queue_free(); await process_frame; await process_frame
	session.sandbox_config.arena = 1
	var scene = load("res://scenes/FreeTraining.tscn").instantiate(); root.add_child(scene)
	assert(scene.arena_index == 1,"Reload must use the environment selected in the tools")
	assert(scene.sandbox_open and scene.sandbox_panel.visible)
	assert(not scene.player.is_physics_processing())
	scene.set_sandbox_open(false)
	assert(scene.player.is_physics_processing())
	scene.player.focus = 100
	assert(scene.player.use_art(0),"Unowned Arts must be usable only in this temporary sandbox")
	assert(scene.player.art_preparing)
	assert(scene.player.arsenal.release(0))
	scene.reset_sandbox()
	assert(scene.player.hp == scene.player.health_cap() and scene.enemy.hp == scene.enemy.health_cap())
	assert(scene.player.global_position.distance_to(scene.enemy.global_position) > 3)
	scene.set_sandbox_open(true)
	scene.queue_free(); await process_frame; await process_frame
	assert(profile == JSON.stringify(PlayerProgress.current().data),"Training must not change economy or equipment")
	assert(memories == session.unlocked_bosses and fingerprint == NetworkManager.fingerprint())
	print("PASS free training: controlled ",ids.size()," models ",ids,"; isolated supplies, unowned Art hold/release, frozen tools, reset, native Samurai hip attachment, no progression mutation")
	quit()
