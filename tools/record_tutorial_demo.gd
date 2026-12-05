extends SceneTree

const OUT := "res://docs/tutorial_demo_evidence/"
var scene: Node

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	run.call_deferred()

func wait_frames(count: int) -> void:
	for i in range(count): await process_frame

func capture(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name_+".png")

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("tutorial_demo_evidence")
	root.get_node("CombatSound").effects_enabled = false
	root.content_scale_size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(OUT)
	var session := GameSession.current()
	assert(session.open_menu() == OK); await wait_frames(20)
	current_scene.screens.open("demo"); await wait_frames(20); await capture("demo-menu")
	assert(session.start_tutorial() == OK); await wait_frames(5); scene = current_scene
	var previous_step := -1; var step_time := 0.0; var acted := -1; var jumped := -1
	for frame in range(2700):
		await process_frame
		var player: Fighter = scene.player; var enemy: Fighter = scene.enemy
		var lesson: TrainingLesson = scene.tutorial
		if lesson.finished: break
		if previous_step != lesson.step:
			previous_step = lesson.step; step_time = 0; acted = -1; jumped = -1
			scene.set_guard_source("evidence",false)
			await capture("tutorial-%02d" % (lesson.step+1))
			if lesson.step == 4: player.global_position = enemy.global_position+Vector3(0,.02,1.0)
		step_time += 1.0/30
		match lesson.step:
			0:
				if player.journal.can_act(player): scene.begin_player_light("evidence"); scene.release_player_light("evidence")
			1: scene.set_guard_source("evidence",true)
			2:
				if enemy.attack_left > 0 and enemy.attack_impact_left < .12 and acted != enemy.attack_serial:
					acted = enemy.attack_serial; scene.set_guard_source("evidence",false); scene.set_guard_source("evidence",true)
			3:
				if enemy.attack_left > 0 and enemy.attack_impact_left < .08 and acted != enemy.attack_serial:
					acted = enemy.attack_serial; player.start_dash()
			4:
				if enemy.attack_left > 0 and enemy.attack_impact_left < .24 and jumped != enemy.attack_serial:
					jumped = enemy.attack_serial; player.request_jump()
				if player.head_stomp_armed and player.global_position.y-enemy.global_position.y > 1.06: player.request_jump()
			5:
				if not scene.deathblow_active: scene.request_posture_execution()
			6:
				if enemy.move_sequence.timeline != null and enemy.move_sequence.timeline.clock > 1.50 and jumped != enemy.attack_serial:
					jumped = enemy.attack_serial; player.request_jump()
				if player.lightning.charged: scene.begin_player_light("evidence"); scene.release_player_light("evidence")
	assert(scene.tutorial.finished,"Scripted live demonstration must complete all seven exercises")
	await wait_frames(15); await capture("tutorial-complete")
	# Normal-speed, uninterrupted recovery with an ordinary hit during the roll.
	assert(session.start_tutorial() == OK); await wait_frames(5); scene = current_scene
	scene.tutorial.set_process(false); scene.enemy.set_physics_process(false)
	var player: Fighter = scene.player
	player.base_character_model = "original"
	player.receive_attack({"hp":20.0,"posture":player.max_posture},"sweep",scene.enemy)
	await wait_frames(45); await capture("knockdown")
	assert(player.start_dash(Vector2.RIGHT))
	await wait_frames(10); player.receive_attack({"hp":10.0,"posture":80.0},"light",scene.enemy)
	await capture("roll-hit")
	await wait_frames(25); assert(player.roll_recovery_left <= 0 and not player.prone_waiting)
	await capture("roll-standing")
	await wait_frames(10)
	GamePreferences.current().data.downloaded_boss_models = true
	assert(session.start_demo("dusk_father") == OK); await wait_frames(12); scene = current_scene
	scene.player.combat_locked = true; scene.enemy.combat_locked = true
	await capture("demo-dusk-father")
	assert(session.start_demo("last_oath") == OK); await wait_frames(12); scene = current_scene
	scene.player.combat_locked = true; scene.enemy.combat_locked = true
	await capture("demo-last-oath")
	print("PASS rendered tutorial: seven real responses in one level, live roll-through-hit recovery and both public Demo fights")
	quit()
