extends SceneTree

var cases := 0
var receipts := []

func _initialize() -> void:
	create_timer(120).timeout.connect(func():quit(1))
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("directional_roll")
	root.get_node("CombatSound").effects_enabled=false
	var floor_body:=StaticBody3D.new();root.add_child(floor_body)
	var collision:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=Vector3(100,1,100);collision.shape=shape
	floor_body.add_child(collision);floor_body.position.y=-.5
	await physics_frame
	for model in ["original","samurai"]:
		var actor:=Fighter.new();actor.is_player=true;actor.use_profile_character=false;actor.base_character_model=model
		root.add_child(actor);actor.set_physics_process(false)
		for heading in [0.0,1.3]:
			for index in range(8):
				actor.reset_for_practice();actor.position=Vector3(0,.02,0)
				actor.visual.rotation=Vector3(-PI*.49,heading,0)
				actor.prone_waiting=true;actor.prone_left=0
				var direction:=Vector2(sin(index*PI/4),-cos(index*PI/4))
				assert(not actor.start_dash(Vector2.ZERO),"No direction must leave player down")
				assert(actor.start_dash(direction))
				var clip:=str(actor.anim_player.current_animation)
				var side:float=-1.0 if clip.ends_with("left") or clip.ends_with("backward") else 1.0
				var origin:=actor.position
				for tick in range(60):
					await physics_frame
					actor.anim_player.advance(1.0/60)
					actor.simulate_step(1.0/60)
					if tick==18:
						var right:=Vector3.RIGHT.rotated(Vector3.UP,actor.visual.rotation.y)
						assert((right*side).dot(actor.roll_direction)>.999,"Rolling axis must match the chosen input")
						assert(actor.roll_recovery_left>0 and not actor.journal.can_act(actor))
				var travel:=Vector2(actor.position.x-origin.x,actor.position.z-origin.z)
				assert(travel.dot(direction)>1.5 and travel.dot(direction)<1.9)
				assert(absf(travel.cross(direction))<.01,"No diagonal drift")
				assert(actor.roll_recovery_left==0 and not actor.prone_waiting)
				assert(absf(angle_difference(actor.visual.rotation.y,heading))<.001,"Recovery must restore combat facing")
				assert(absf(actor.visual.rotation.x)<.001 and absf(actor.visual.rotation.z)<.001)
				receipts.append({"model":model,"heading":heading,"direction":str(direction),"clip":clip,"distance_m":travel.length()})
				cases+=1
		actor.queue_free();await process_frame
	assert(cases==32)
	var file:=FileAccess.open("res://docs/shoulder_roll_evidence/roll-checks.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"cases":receipts,"timing_s":PlayerArsenal.ROLL_DURATION,"fingerprint":NetworkManager.fingerprint()},"\t"))
	print("PASS directional recovery: 32 model/heading/input cases; exact travel, aligned rolling axis, manual input, locked actions and restored facing")
	quit()
