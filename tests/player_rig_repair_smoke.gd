extends SceneTree

var max_native_finger_deviation:=0.0
var minimum_clearance:=INF
var samples:=0
var failures:=[]

func _initialize() -> void:
	create_timer(120).timeout.connect(func():quit(1))
	run.call_deferred()

func measure(actor:Fighter,model:String,thrust:bool) -> void:
	var driver:=actor.base_character.pose_driver
	driver.apply_pose()
	var rig:Skeleton3D=actor.base_character.skeleton
	for side in ["l","r"]:
		for finger in ["index","middle","ring","pinky","thumb"]:
			for segment in range(1,4):
				var bone:=rig.find_bone("%s_0%d_%s"%[finger,segment,side])
				assert(rig.get_bone_pose_rotation(bone).angle_to(Quaternion.IDENTITY)<1.25,"Finger rest rotation must not be applied twice")
	if model=="samurai":
		var adapter=actor.base_character.get_node("SamuraiSecondBase");adapter.sync_pose()
		rig=adapter.target
		for bone in adapter.native_fingers:
			var side:String=adapter.native_fingers[bone][0]
			var wrist:int=adapter.find(side+"_hand_")
			var actual:Vector3=rig.get_bone_global_pose(wrist).affine_inverse()*rig.get_bone_global_pose(bone).origin
			var original:Vector3=rig.get_bone_global_rest(wrist).affine_inverse()*rig.get_bone_global_rest(bone).origin
			max_native_finger_deviation=maxf(max_native_finger_deviation,actual.distance_to(original))
		for error in adapter.hand_errors.values():assert(error<.04)
	if thrust:
		var source:=rig
		var adapter=actor.base_character.get_node_or_null("SamuraiSecondBase")
		var chest_id:int=source.find_bone("spine_03") if adapter==null else adapter.find("chest_")
		var chest:Vector3=actor.visual.to_local(source.to_global(source.get_bone_global_pose(chest_id).origin))
		for side in ["l","r"]:
			var elbow_id:int=source.find_bone("lowerarm_"+side) if adapter==null else adapter.find(side.to_upper()+"_forarm_")
			var wrist_id:int=source.find_bone("hand_"+side) if adapter==null else adapter.find(side.to_upper()+"_hand_")
			var elbow:Vector3=actor.visual.to_local(source.to_global(source.get_bone_global_pose(elbow_id).origin))
			var wrist:Vector3=actor.visual.to_local(source.to_global(source.get_bone_global_pose(wrist_id).origin))
			for step in range(11):
				var distance:float=((elbow.lerp(wrist,step/10.0)-chest)/Vector3(.275,.345,.215)).length()
				minimum_clearance=minf(minimum_clearance,distance)
				if distance<=1.0:failures.append({"model":model,"clip":actor.anim_player.current_animation,"at":actor.anim_player.current_animation_position,"side":side,"step":step,"point":str(elbow.lerp(wrist,step/10.0)),"chest":str(chest),"distance":distance})
	samples+=1

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("player_rig_repair")
	root.get_node("CombatSound").effects_enabled=false
	for model in ["original","samurai"]:
		var actor:=Fighter.new();actor.is_player=true;actor.use_profile_character=false;actor.base_character_model=model;root.add_child(actor);actor.set_physics_process(false)
		for pose in ["idle","walk","guard_right","guard_left","charge","thrust","light","heavy","heal"]:
			actor.clear_actions();actor.base_character.pose_driver.reset_blend()
			actor.base_character.pose_driver.guard_side_override=-1 if pose=="guard_left" else 1
			if pose.begins_with("guard"):actor.begin_guard()
			elif pose=="charge":actor.light_pending=true;actor.anim_player.play("charge")
			elif pose in ["thrust","light","heavy"]:actor.start_attack(pose)
			else:actor.anim_player.play(pose)
			for tick in range(36):
				actor.anim_player.seek(tick/60.0,true)
				measure(actor,model,pose in ["charge","thrust"])
				await process_frame
		actor.queue_free();await process_frame;await process_frame
	assert(max_native_finger_deviation<.001,"Native finger shapes must remain intact through retargeting")
	assert(samples==648,"Every requested pose sample must complete")
	if not failures.is_empty():
		failures.sort_custom(func(a,b):return a.distance<b.distance)
		print("FAIL THRUST CLEARANCE min=",minimum_clearance," ",failures.slice(0,12))
		quit(1);return
	var file:=FileAccess.open("res://docs/player_safety_revision_evidence/rig-checks.json",FileAccess.WRITE);file.store_string(JSON.stringify({"samples":samples,"native_finger_relative_error":max_native_finger_deviation,"thrust_forearm_torso_proxy_min":minimum_clearance,"note":"Proxy and bone checks, not exhaustive mesh self-collision"},"\t"));file.close()
	print("PASS player rig repair: ",samples," poses; native fingers intact; thrust forearms clear; palm attachment retained")
	quit()
