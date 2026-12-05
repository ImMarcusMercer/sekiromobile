extends SceneTree

var scene: Node
const DT := 1.0/60

func _initialize() -> void:
	create_timer(150).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle(frames := 5) -> void:
	for i in range(frames): await process_frame

func step_time(seconds: float, training := true) -> void:
	for i in range(ceili(seconds/DT)):
		await physics_frame
		for actor in [scene.player,scene.enemy]:
			if not actor.roll_clock_manual: actor.anim_player.advance(DT)
			actor.simulate_step(DT)
		if training: scene.tutorial._process(DT)
		await process_frame

func freeze_drivers() -> void:
	scene.set_process(false); scene.player.set_physics_process(false); scene.enemy.set_physics_process(false)
	if is_instance_valid(scene.tutorial): scene.tutorial.set_process(false)
	if is_instance_valid(scene.encounter_mechanics): scene.encounter_mechanics.set_process(false)

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("tutorial_demo")
	root.get_node("CombatSound").effects_enabled = false
	var session := GameSession.current(); var progress := PlayerProgress.current()
	session.unlocked_bosses.clear(); progress.data.cleared_stages = []
	var saved: Dictionary = progress.data.duplicate(true)
	assert(session.start_tutorial() == OK); await settle(); scene = current_scene; freeze_drivers()
	var one_level := scene.get_instance_id(); var lesson: TrainingLesson = scene.tutorial
	assert(lesson.LESSONS.size() == 7 and lesson.step == 0)
	await step_time(.2)
	for i in range(2):
		scene.player.start_attack("light"); await step_time(.65)
	assert(lesson.step == 1,"Two real basic hits must introduce blocking")
	scene.player.begin_guard(); scene.player.deflect_left = 0
	scene.enemy.start_attack("light"); await step_time(.5)
	assert(lesson.step == 2,"A held block must introduce deflection")
	scene.player.end_guard(); scene.enemy.start_attack("light"); await step_time(.10)
	scene.player.begin_guard(); await step_time(.4)
	assert(lesson.step == 3,"A real deflection must introduce Mikiri")
	scene.enemy.start_attack("thrust")
	await step_time(maxf(0,scene.enemy.attack_impact_left-.07))
	assert(scene.player.start_dash(Vector2.ZERO)); await step_time(.4)
	assert(lesson.step == 4,"A real Mikiri must introduce the sweep counter")
	scene.player.position.z = scene.enemy.position.z+1.0
	await step_time(.15); scene.enemy.start_attack("sweep")
	assert(scene.player.request_jump()); await step_time(.27)
	assert(lesson.step == 4,"First jump must not complete the counter")
	assert(scene.player.request_jump()); await step_time(.1)
	assert(lesson.step == 5,"Only the second-jump head stomp may advance")
	await step_time(.2)
	assert(scene.request_posture_execution()); assert(scene.deathblow_active)
	scene.deathblow_tween.kill(); scene.update_deathblow(scene.DEATHBLOW_IMPACT); scene.finish_deathblow()
	await step_time(.05)
	assert(lesson.step == 6,"Deathblow must lead to lightning without ending the level")
	lesson.attack_clock = 0; await step_time(.1)
	assert(scene.enemy.move_sequence.active_id == "oath_storm_spear_verdict")
	# Jump near the actual storm impact, then use the normal attack input to return it.
	await step_time(1.45)
	assert(scene.player.request_jump()); await step_time(.38)
	assert(scene.player.lightning.charged,"The real lightning effect must be caught airborne")
	scene.player.begin_light_input(); await step_time(.05)
	assert(lesson.finished and scene.game_over and lesson.successful_steps == [0,1,2,3,4,5,6])
	assert(scene.get_instance_id() == one_level and scene.results_title.text == "TRAINING COMPLETE")
	assert(progress.data == saved)
	print("PASS tutorial: real slash/block/deflect/Mikiri/second-jump/deathblow/lightning return, seven steps in one level")
	assert(session.start_demo() == OK); await settle(); scene = current_scene; freeze_drivers()
	assert(session.mode == "demo" and session.boss_id == "dusk_father" and scene.enemy.ai_style == "father")
	assert(not session.permits_rewards() and not session.uses_persistent_inventory())
	assert(session.available_item("vitality_flask") == session.PRACTICE_FLASKS)
	assert(session.activate_item("vitality_flask") == OK and progress.data == saved)
	session.checkpoint = {"preserve":"campaign checkpoint sentinel"}
	scene.show_results(false); assert(session.checkpoint.has("preserve"))
	scene.show_results(true); assert(scene.results_next.visible and not scene.results_retry_save.visible)
	assert(session.next_demo_round() == OK); await settle(); scene = current_scene; freeze_drivers()
	assert(session.boss_id == "last_oath" and scene.enemy.ai_style == "oath" and scene.player.hearts == 3)
	assert(session.available_item("vitality_flask") == session.PRACTICE_FLASKS)
	scene.enemy.set_meta("guided_training",true)
	for remaining_hearts in [2,1]:
		for actor in [scene.player,scene.enemy]:
			actor.clear_actions(); actor.combat_locked = false; actor.stagger_left = 0; actor.reaction_left = 0
		scene.game_over = false
		scene.player.position = scene.enemy.position+Vector3(0,0,2)
		scene.enemy.begin_stagger()
		assert(scene.request_posture_execution())
		scene.deathblow_tween.kill(); scene.update_deathblow(scene.DEATHBLOW_IMPACT); scene.finish_deathblow()
		assert(scene.enemy.hearts == remaining_hearts and scene.enemy.oath_phase_pending == 4-remaining_hearts)
		scene.enemy.simulate_step(DT)
		assert(scene.enemy.phase_transition_left > 0 and scene.enemy.anim_player.current_animation in ["oath/equip","oath/storm_awaken"])
		await step_time(2,false)
	scene.show_results(true); assert(not scene.results_next.visible)
	assert(progress.data == saved and session.unlocked_bosses.is_empty() and session.checkpoint.has("preserve"))
	assert(session.start_demo("last_oath") == OK); await settle(); scene = current_scene; freeze_drivers()
	assert(session.boss_id == "last_oath" and session.trial_bosses.size() == 1)
	print("PASS public Demo Mode: direct bosses and two-fight run without unlocks, fresh supplies, no rewards/profile/checkpoint mutation")
	quit()
