extends BaseCharacterPose

# Only instantiated by the menu. Uses the existing limb solver and native
# Samurai adapter, without adding gameplay animation tracks or combat events.
const DATA = preload("res://assets/characters/animations/menu/menu_cinematic.json")
var cinematic := false
var clock := 0.0
var hold_static := false
var grip_errors := {}
var foot_errors := {}
var inspection := {}
var payload: Dictionary = DATA.data

func sample(at: float) -> Dictionary:
	var keys: Array = payload["keys"]
	var time := fposmod(at,float(payload.duration))
	for i in range(keys.size()-1):
		var a: Dictionary = keys[i]; var b: Dictionary = keys[i+1]
		if time > float(b.t): continue
		var weight := smoothstep(0,1,inverse_lerp(float(a.t),float(b.t),time))
		var result := {}
		for key in a:
			if key == "t": continue
			result[key] = Vector3(a[key][0],a[key][1],a[key][2]).lerp(Vector3(b[key][0],b[key][1],b[key][2]),weight)
		return result
	return {}

func apply_pose() -> void:
	if not cinematic:
		super.apply_pose(); return
	if not is_instance_valid(fighter) or rig == null or rest.is_empty(): return
	var p := sample(0.0 if hold_static else clock)
	if not hold_static: clock += minf(get_process_delta_time(),.05)
	rig.reset_bone_poses()
	var frame := rig.global_basis.orthonormalized().inverse()*controls.global_basis.orthonormalized()
	for specification in [["pelvis",p.hips,p.hip],["spine_01",p.chest*.62,Vector3.ZERO],["spine_03",p.chest*.38,Vector3.ZERO],["Head",p.head,Vector3.ZERO]]:
		var id: int = bone_ids[specification[0]]
		var pose := rig.get_bone_global_pose(id)
		pose.origin += rig.global_basis.inverse()*controls.global_basis*(specification[2] as Vector3)
		pose.basis = frame*Basis.from_euler(specification[1])*frame.inverse()*pose.basis
		set_global(id,pose)
	# Feet retain their bind-pose sole orientation; the lowered pelvis is solved
	# against two fixed floor goals, never against a bobbing boot control.
	for side in ["l","r"]:
		var id: int = bone_ids["foot_"+side]
		var goal: Vector3 = rest[id].origin+rig.global_basis.inverse()*controls.global_basis*p["left" if side=="l" else "right"]
		var pole := rig.to_local(controls.to_global(Vector3(-.4 if side=="l" else .4,.65,-1)))
		solve_limb("thigh_"+side,"calf_"+side,"foot_"+side,goal,pole,rest[id].basis)
		foot_errors[side] = rig.to_global(rig.get_bone_global_pose(id).origin).distance_to(rig.to_global(goal))
	var correction: Array = payload.corrections.get(fighter.base_character_model,payload.corrections.original).grip
	var grip: Vector3 = p.grip+Vector3(correction[0],correction[1],correction[2])
	var blade: Vector3 = p.blade.normalized()
	var across := blade.cross(Vector3.BACK).normalized()
	var weapon := frame*Basis(across,blade,across.cross(blade).normalized())
	for side in ["r","l"]:
		var basis := weapon*(RIGHT_GRIP if side=="r" else LEFT_GRIP)
		var contact := controls.to_global(grip-(blade*.17 if side=="l" else Vector3.ZERO))
		var wrist := rig.to_local(contact)-basis*PALM
		var pole := rig.to_local(controls.to_global(p["pole_"+side]))
		solve_limb("upperarm_"+side,"lowerarm_"+side,"hand_"+side,wrist,pole,basis)
		grip_errors[side] = rig.to_global(rig.get_bone_global_pose(bone_ids["hand_"+side])*PALM).distance_to(contact)
		inspection[side] = {"contact":controls.to_local(contact),"shoulder":controls.to_local(rig.to_global(rig.get_bone_global_pose(bone_ids["upperarm_"+side]).origin)),"hand":controls.to_local(rig.to_global(rig.get_bone_global_pose(bone_ids["hand_"+side])*PALM))}
		for finger in ["index","middle","ring","pinky","thumb"]:
			for segment in range(1,4):
				var id: int = bone_ids.get("%s_0%d_%s" % [finger,segment,side],-1)
				if id >= 0: rig.set_bone_pose_rotation(id,Quaternion(Vector3.RIGHT,-.38 if finger=="thumb" else [-.65,-.90,-.65][segment-1]*(-1.0 if side=="l" else 1.0)))
