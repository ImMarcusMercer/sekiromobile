extends SceneTree

func _initialize() -> void:
	create_timer(100).timeout.connect(func(): quit(1))
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("posture_roll_recovery")
	root.get_node("CombatSound").effects_enabled = false
	var floor_body := StaticBody3D.new(); root.add_child(floor_body)
	var collision := CollisionShape3D.new(); var shape := BoxShape3D.new()
	shape.size = Vector3(100,1,100); collision.shape = shape; floor_body.add_child(collision); floor_body.position.y = -.5
	await physics_frame
	var cases := 0
	for model in ["original","samurai"]:
		var actor := Fighter.new(); actor.is_player = true; actor.use_profile_character = false; actor.base_character_model = model
		root.add_child(actor); actor.set_physics_process(false)
		for amount in [actor.max_posture,actor.max_posture+200]:
			actor.reset_for_practice(); actor.position = Vector3(0,.02,0)
			actor.receive_attack({"hp":0.0,"posture":amount},"light")
			assert(actor.hearts == 3 and actor.hp == actor.health_cap() and actor.stagger_left > 0)
			actor.lose_heart(); assert(actor.hearts == 3,"Posture alone must never spend a heart")
			actor.simulate_step(Fighter.STAGGER_DURATION+.05)
			assert(actor.hearts == 3 and actor.posture == 0)
		actor.reset_for_practice(); actor.begin_guard(); actor.deflect_left = 0; actor.posture = actor.max_posture-1
		actor.receive_attack({"hp":500.0,"posture":200.0},"light")
		assert(actor.hearts == 3 and actor.hp == actor.health_cap() and actor.stagger_left > 0)
		for hz in [15,30,60]:
			var dt: float = 1.0/hz
			for fallen in ["front","back","left","right"]:
				for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
					actor.reset_for_practice(); actor.position = Vector3(0,.02,0)
					actor.floor_variant = fallen; actor.prone_waiting = true
					actor.visual.rotation = actor.floor_euler()
					assert(actor.start_floor_roll(direction))
					assert(actor.roll_clock_manual)
					var hit := false
					for tick in range(ceili(PlayerArsenal.ROLL_DURATION/dt)+1):
						if actor.roll_recovery_left <= 0: break
						actor.simulate_step(dt)
						if actor.roll_elapsed >= .3 and not hit:
							hit = true; var at := actor.roll_elapsed
							actor.receive_attack({"hp":10.0,"posture":actor.max_posture},"light")
							assert(actor.roll_recovery_left > 0 and not actor.prone_waiting and actor.roll_elapsed == at)
						if actor.roll_recovery_left > 0:
							assert(absf(actor.anim_player.current_animation_position-actor.roll_elapsed) < .002)
					assert(actor.hearts == 3 and actor.hp == actor.health_cap()-10 and actor.posture == 0)
					assert(not actor.roll_clock_manual and actor.anim_player.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE)
					assert(actor.roll_recovery_left == 0 and not actor.prone_waiting and actor.reaction_left == 0)
					assert(absf(actor.visual.rotation.x) < .001 and absf(actor.visual.rotation.z) < .001 and absf(actor.visual.position.y) < .001)
					assert(actor.anim_player.current_animation == "idle")
					cases += 1
		# A genuine vitality death can interrupt recovery; never restore the old prone state afterward.
		actor.reset_for_practice(); actor.prone_waiting = true; actor.start_floor_roll(Vector2.RIGHT)
		actor.receive_attack({"hp":actor.health_cap()+1,"posture":actor.max_posture},"light")
		assert(actor.hearts == 2 and actor.hp == actor.health_cap() and not actor.prone_waiting and actor.roll_recovery_left == 0)
		assert(not actor.roll_clock_manual)
		actor.queue_free(); await process_frame
	print("PASS posture/recovery: posture-only and blocked breaks preserve hearts, legal vitality death, ",cases," model/orientation/direction/15-30-60Hz roll cases; hits preserve recovery, final pose and clock restored")
	quit()
