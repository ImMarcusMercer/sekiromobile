extends SceneTree

var actors: Array[Fighter] = []
var maximum_length_error := 0.0
var minimum_forward_knee := INF
var rest_lengths := {}

func _initialize() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	check.call_deferred()

func measure(actor: Fighter, choice: String) -> void:
	actor.base_character.pose_driver.apply_pose()
	var skeleton: Skeleton3D = actor.base_character.skeleton
	var pairs := [["thigh_l","calf_l","foot_l"],["thigh_r","calf_r","foot_r"]]
	if choice == "samurai":
		var adapter = actor.base_character.get_node("SamuraiSecondBase")
		adapter.sync_pose(); skeleton = adapter.target
		pairs = [["L_leg_","L_knee_","L_ankle_"],["R_leg_","R_knee_","R_ankle_"]]
	for pair in pairs:
		var points := []
		for name_ in pair:
			var index: int = skeleton.find_bone(name_) if choice == "original" else actor.base_character.get_node("SamuraiSecondBase").find(name_)
			assert(index >= 0)
			var pose := skeleton.get_bone_global_pose(index)
			assert(pose.is_finite())
			points.append(actor.visual.to_local(skeleton.to_global(pose.origin)))
		for segment in range(2):
			var key: String = choice+str(pair[0])+str(segment)
			var length_: float = points[segment].distance_to(points[segment+1])
			if not rest_lengths.has(key): rest_lengths[key] = length_
			maximum_length_error = maxf(maximum_length_error,absf(length_-float(rest_lengths[key])))
		var axis: Vector3 = (points[2]-points[0]).normalized()
		var bend: Vector3 = points[1]-points[0]
		bend -= axis*bend.dot(axis)
		if actor.attack_left <= 0 and actor.prone_left <= 0: minimum_forward_knee = minf(minimum_forward_knee,bend.dot(Vector3.FORWARD))

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("player_gait")
	root.get_node("CombatSound").effects_enabled = false
	var fingerprint := NetworkManager.fingerprint()
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var collision := CollisionShape3D.new(); var box := BoxShape3D.new();box.size = Vector3(200,1,200);collision.shape = box;floor_.add_child(collision);root.add_child(floor_)
	var shape_sizes := []
	for choice in ["original","samurai"]:
		var actor := Fighter.new(); actor.is_player = true; actor.use_profile_character = false; actor.base_character_model = choice
		root.add_child(actor);actor.position = Vector3(actors.size()*3,.05,0);actor.target_locked = true;actors.append(actor)
		var hurt := actor.hurt_volume.get_child(0).shape as CapsuleShape3D
		shape_sizes.append(Vector2(hurt.radius,hurt.height))
	for frame in range(120):
		await physics_frame
		for index in range(actors.size()): measure(actors[index],"original" if index == 0 else "samurai")
	var samurai = actors[1].base_character.get_node("SamuraiSecondBase")
	var left: Vector3 = actors[1].visual.to_local(samurai.target.to_global(samurai.target.get_bone_global_pose(samurai.find("L_ankle_")).origin))
	var right: Vector3 = actors[1].visual.to_local(samurai.target.to_global(samurai.target.get_bone_global_pose(samurai.find("R_ankle_")).origin))
	assert(absf(left.x-right.x) < .40,"Native bind-pose splay must not remain in the gameplay stance")
	assert(absf(left.z-right.z) < .20,"Native asymmetric source stagger must not be added to the normal stance")
	for direction in [Vector2(0,-.35),Vector2(0,-1),Vector2(0,.5),Vector2(.5,0),Vector2.ZERO]:
		for actor in actors: actor.move_axis = direction
		for frame in range(90):
			await physics_frame
			for index in range(actors.size()): measure(actors[index],"original" if index == 0 else "samurai")
	assert(maximum_length_error < .005,"Leg segments must retain native length; do not stretch the body to reach feet")
	assert(minimum_forward_knee > -.015,"Knees must retain their forward bend plane")
	assert(NetworkManager.fingerprint() == fingerprint)
	for index in range(actors.size()):
		var hurt := actors[index].hurt_volume.get_child(0).shape as CapsuleShape3D
		assert(Vector2(hurt.radius,hurt.height) == shape_sizes[index])
	var report := {"samurai_idle_ankle_width_m":absf(left.x-right.x),"samurai_idle_stagger_m":absf(left.z-right.z),
		"maximum_leg_segment_length_error_m":maximum_length_error,"minimum_forward_knee_projection_m":minimum_forward_knee,
		"models":["original","samurai"],"simulation":"Real physics ticks with presentation sampling; no gameplay mutation",
		"combat_fingerprint":fingerprint,"hitboxes_unchanged":true,"android":"UNTESTED"}
	DirAccess.make_dir_recursive_absolute("res://docs/player_model_update")
	var file := FileAccess.open("res://docs/player_model_update/gait-checks.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"\t"));file.close()
	print("PASS both player gaits: native leg lengths, forward knees, corrected Samurai stance, unchanged combat/hurt volumes; max length drift=",maximum_length_error)
	quit()
