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
			if offset.length() <= 1.0: failures.append({"model":model,"frame":sample_frame,"arm":side,"clip":str(actor.anim_player.assigned_animation),"point":str(point)})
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
	preload("res://tests/oath_test_fixture.gd").isolate("reference_pose_clearance")
	root.get_node("CombatSound").effects_enabled = false
	GameSession.current().mode = "test"
	for model in ["original","samurai"]:
		var actor := Fighter.new(); actor.is_player = true; actor.use_profile_character = false; actor.base_character_model = model
		root.add_child(actor); actor.set_physics_process(false)
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for clip in ["arsenal/one_mind_hold","arsenal/one_mind","arsenal/mortal_draw","arsenal/dragon_flash"]:
			actor.clear_actions(); actor.reaction_left = 0
			actor.anim_player.play(clip); actor.anim_player.advance(0)
			actor.art_preparing = clip.ends_with("hold")
			actor.attack_kind = "art_mortal_draw" if "mortal_draw" in clip else "art_one_mind"
			actor.attack_left = 5 if not actor.art_preparing else 0
			for frame in range(61):
				sample_frame = frame
				actor.anim_player.seek(frame/60.0*actor.anim_player.current_animation_length,true)
				await process_frame
				sample_actor(actor,model)
			print("POSE ",model," ",clip," cumulative proxy failures ",failures.size()," left ",failures.filter(func(e):return e.model==model and e.arm==0).size()," right ",failures.filter(func(e):return e.model==model and e.arm==1).size())
		actor.queue_free(); await process_frame
	assert(maximum_length_drift < .005)
	DirAccess.make_dir_recursive_absolute("res://docs/reference_combat_evidence")
	var file := FileAccess.open("res://docs/reference_combat_evidence/pose-checks.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"sampled_poses":samples,"minimum_proxy_distance":minimum_clearance,"maximum_arm_length_drift_m":maximum_length_drift,"forearm_proxy_intersections":failures,"scope":"Original and Samurai, held draw/One Mind/Mortal Draw/Dragon Flash; conservative torso proxy, not exhaustive mesh self-collision","physical_android":"PENDING"},"\t"))
	file.close()
	if not failures.is_empty():
		print("FAIL reference pose clearance ",failures.slice(0,32)); quit(1); return
	print("PASS reference motion clearance / ",samples," sampled poses / min proxy ",minimum_clearance)
	quit()
