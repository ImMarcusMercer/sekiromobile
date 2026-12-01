extends SceneTree

var actors: Array[Fighter] = []
var maximum_length_drift := 0.0
var minimum_clearance := INF
var lengths := {}
var samples := 0
var failures := []
var sample_frame := 0

func _initialize() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	check.call_deferred()

func sample_actor(actor: Fighter, model: String) -> void:
	actor.base_character.pose_driver.apply_pose()
	var rig: Skeleton3D = actor.base_character.skeleton
	var names := ["spine_03","upperarm_l","lowerarm_l","hand_l","upperarm_r","lowerarm_r","hand_r"]
	if model == "samurai":
		var adapter = actor.base_character.get_node("SamuraiSecondBase")
		adapter.sync_pose(); rig = adapter.target
		names = ["chest_","L_arm_","L_forarm_","L_hand_","R_arm_","R_forarm_","R_hand_"]
	var points := []
	for name_ in names:
		var index: int = rig.find_bone(name_) if model == "original" else actor.base_character.get_node("SamuraiSecondBase").find(name_)
		var pose := rig.get_bone_global_pose(index)
		assert(pose.is_finite())
		points.append(actor.visual.to_local(rig.to_global(pose.origin)))
	for side in range(2):
		for segment in range(2):
			var key := model+str(side)+str(segment)
			var length_: float = points[segment+1+side*3].distance_to(points[segment+2+side*3])
			if not lengths.has(key): lengths[key] = length_
			maximum_length_drift = maxf(maximum_length_drift,absf(length_-float(lengths[key])))
	# Conservative torso ellipsoid plus forearm thickness. This is a pose
	# regression proxy, not a claim of exhaustive triangle self-collision.
	var center: Vector3 = points[0]+Vector3(0,-.02,0)
	for side in range(2):
		for step in range(11):
			var point: Vector3 = points[2+side*3].lerp(points[3+side*3],step/10.0)
			var offset := (point-center)/Vector3(.275,.345,.215)
			minimum_clearance = minf(minimum_clearance,offset.length())
			if offset.length() <= 1.0: failures.append({"model":model,"frame":sample_frame,"arm":side,"point":str(point)})
	if actor.guarding and actor.base_character.pose_driver.guard_blend > .95:
		assert(points[3].z < center.z-.20,model+" supporting wrist must remain in front of chest")
		var driver := actor.base_character.pose_driver
		if absf(driver.guard_side) > .99:
			var source := actor.base_character.skeleton
			var hand := source.get_bone_global_pose(source.find_bone("hand_r"))
			var blade_world := source.global_basis*hand.basis*BaseCharacterPose.RIGHT_GRIP.inverse()*actor.katana_model.basis.x
			var blade := (actor.visual.global_basis.inverse()*blade_world).normalized()
			assert(blade.y > .25 and blade.x*driver.guard_side < -.50,"Guard blade must point upward to the opposite side: "+str(blade))
	samples += 1

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("player_guard_clearance")
	root.get_node("CombatSound").effects_enabled = false
	var fingerprint := NetworkManager.fingerprint()
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var collider := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(100,1,100); collider.shape = box; floor_.add_child(collider); root.add_child(floor_)
	for model in ["original","samurai"]:
		var actor := Fighter.new(); actor.is_player = true; actor.use_profile_character = false; actor.base_character_model = model; root.add_child(actor); actor.position.x = actors.size()*3; actors.append(actor)
	for frame in range(660):
		sample_frame = frame
		for actor in actors:
			actor.base_character.pose_driver.guard_side_override = -1.0 if frame in range(180,480) else 1.0
			if frame in [60,420]: actor.begin_guard()
			if frame in [300,540]: actor.end_guard()
			actor.move_axis = Vector2(.3,0) if frame in range(180,270) else Vector2.ZERO
			if frame in [150,450]: actor.visual.rotation.y = 1.2
			if frame in [240,510]: actor.visual.rotation.y = -2.0
		await physics_frame
		for index in range(actors.size()): sample_actor(actors[index],"original" if index == 0 else "samurai")
	assert(maximum_length_drift < .005,"Arm segments must not stretch during guard")
	if not failures.is_empty():
		print("FAIL clearance: ",failures.slice(0,12)); quit(1); return
	# Automatic selection follows the visible incoming side and latches once
	# per attack, instead of flickering as a sword crosses the center line.
	var enemy := Fighter.new(); enemy.ai_style = "training"; root.add_child(enemy); enemy.set_physics_process(false)
	for actor in actors:
		var driver := actor.base_character.pose_driver
		driver.guard_side_override = 0; actor.opponent = enemy
		enemy.attack_left = 0; enemy.global_position = actor.visual.to_global(Vector3(1,0,-2)); driver.update_guard_side(1)
		assert(driver.guard_side_target == 1)
		enemy.global_position = actor.visual.to_global(Vector3(-1,0,-2)); driver.update_guard_side(1)
		assert(driver.guard_side_target == -1)
		enemy.attack_left = 1; enemy.attack_serial += 1
		enemy.sword_pivot.global_position = actor.visual.to_global(Vector3(.7,1.8,-1)); driver.update_guard_side(1)
		assert(driver.guard_side_target == 1)
		enemy.sword_pivot.global_position = actor.visual.to_global(Vector3(-.7,1.8,-1)); driver.update_guard_side(1)
		assert(driver.guard_side_target == 1,"One attack must retain its selected side")
		enemy.attack_serial += 1; driver.update_guard_side(1)
		assert(driver.guard_side_target == -1)
	assert(fingerprint == NetworkManager.fingerprint())
	DirAccess.make_dir_recursive_absolute("res://docs/player_guard_update")
	var file := FileAccess.open("res://docs/player_guard_update/checks.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"samples":samples,"arms":["left","right"],"variants":["right_up_left","left_up_right"],"automatic_selection_and_attack_latching":"PASS","minimum_forearm_torso_proxy_distance_normalized":minimum_clearance,"max_arm_length_drift_m":maximum_length_drift,"fingerprint":fingerprint,"android":"UNTESTED"},"\t")); file.close()
	print("PASS player guard clearance: ",samples," poses; minimum proxy distance=",minimum_clearance,"; arm length drift=",maximum_length_drift)
	quit()
