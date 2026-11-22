extends SceneTree

func _initialize() -> void:
	call_deferred("run_match")

func run_match() -> void:
	var scene = load("res://labs/boss_assets/bridge_guardian/Playable.tscn").instantiate()
	root.add_child(scene)
	root.get_node("CombatSound").effects_enabled = false
	Engine.max_fps = 0
	seed(4217)
	var profile_before := PlayerProgress.current().data.duplicate(true)
	var observed := {}
	var seconds := 0.0
	for tick in range(36000):
		await physics_frame
		seconds += 1.0/60
		var player: Fighter = scene.player
		var enemy: Fighter = scene.enemy
		observed[enemy.anim_player.assigned_animation] = true
		if (player.hearts <= 0 or enemy.hearts <= 0) and not scene.deathblow_active: break
		if scene.game_over: continue
		var toward := enemy.global_position - player.global_position
		toward.y = 0
		var incoming := enemy.attack_left > 0 and enemy.attack_impact_left > 0 and enemy.attack_impact_left < .13
		if incoming:
			if CombatRules.warning_type(enemy.attack_kind) == "SWEEP": player.command("jump")
			elif CombatRules.warning_type(enemy.attack_kind) == "THRUST": player.command("dash")
			else: scene.set_guard_source("bot",true)
		elif enemy.attack_left <= 0 or enemy.attack_impact_left < -.08: scene.set_guard_source("bot",false)
		var movement := toward.normalized() if toward.length() > 2.0 else Vector3.ZERO
		scene.joystick.value = Vector2(movement.dot(scene.camera.global_basis.x.normalized()),movement.dot(Vector3(scene.camera.global_basis.z.x,0,scene.camera.global_basis.z.z).normalized()))
		if enemy.deathblow_available(): scene.request_posture_execution()
		elif not incoming and not player.guarding and tick % 55 == 0: player.command("heavy")
		if player.hp < 500 and enemy.attack_left <= 0: scene.use_item_slot(0)
	var report := {"scope":"Accelerated headless fixed 60Hz actual encounter, public player commands vs normal boss AI. No stat changes. Not a real-time performance result.","simulation_seconds":seconds,"completed":scene.player.hearts<=0 or scene.enemy.hearts<=0,"player_hearts":scene.player.hearts,"boss_hearts":scene.enemy.hearts,"clips_observed":observed.keys(),"profile_unchanged":profile_before==PlayerProgress.current().data,"player_events":scene.player.journal.events,"boss_events":scene.enemy.journal.events}
	var file := FileAccess.open("res://docs/boss_integration_v2/bridge_full_encounter.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("Full Bridge encounter: completed=",report.completed," simulation seconds=",seconds," player/boss hearts=",report.player_hearts,"/",report.boss_hearts)
	scene.queue_free()
	await process_frame
	await process_frame
	CombatAudio.stop_effects()
	await create_timer(.12).timeout
	quit(0 if report.completed and report.profile_unchanged else 1)
