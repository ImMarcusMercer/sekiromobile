extends "res://scripts/samurai_base.gd"

# Native weighted skin driven by existing authored game controls. No damage code.
var profile := {}
var lookup := {}
var role := ""
var model: Node3D
var unarmed := false

func clean(value: String) -> String:
	return value.to_lower().replace(".","_").replace("-","_").replace(" ","_")

func find(prefix: String) -> int:
	var aliases := {"HIP_":"pelvis","spine_":"spine_01","chest_":"spine_03","neck_":"neck_01","head_":"Head"}
	var canonical: String = aliases.get(prefix,prefix)
	for side in ["L","R"]:
		var suffix: String = side.to_lower()
		var parts := {"shoulder_":"clavicle","arm_":"upperarm","forarm_":"lowerarm","hand_":"hand","leg_":"thigh","knee_":"calf","ankle_":"foot","foot_":"foot","f1_":"index_01","m1_":"middle_01"}
		for part in parts:
			if prefix == side+"_"+part: canonical = parts[part]+"_"+suffix
	var native: String = profile.bones.get(canonical,canonical)
	if lookup.has(native): return lookup[native]
	var wanted := clean(native)
	for bone in range(target.get_bone_count()):
		if clean(str(target.get_bone_name(bone))) == wanted:
			lookup[native] = bone
			return bone
	for bone in range(target.get_bone_count()):
		if clean(str(target.get_bone_name(bone))).begins_with(wanted):
			lookup[native] = bone
			return bone
	lookup[native] = -1
	return -1

func apply_outfit_tint(_tint: Color) -> void:
	pass

func initialize_skin(fighter: Fighter, definition: Dictionary, calibration: Dictionary, id: String) -> void:
	actor = fighter
	profile = definition
	role = id
	unarmed = bool(profile.unarmed)
	source = actor.base_character.skeleton
	sword_local = actor.katana_model.position
	for mesh in actor.base_character.find_children("*","MeshInstance3D",true,false):
		if actor.katana_model.is_ancestor_of(mesh) or mesh == actor.flask_model: continue
		var sheath := source.find_child("ScabbardBack",true,false)
		if not unarmed and sheath != null and sheath.is_ancestor_of(mesh): continue
		mesh.hide()
	actor.katana_model.visible = not unarmed
	model = load(profile.model).instantiate()
	model.name = "DownloadedBossModel"
	actor.base_character.add_child(model)
	target = model.find_children("*","Skeleton3D",true,false)[0]
	for animator in model.find_children("*","AnimationPlayer",true,false): animator.stop(); animator.active = false
	if role == "warden_orc":
		# The supplied left hand is parented to the RIGHT hand. Repair the
		# hierarchy without changing global rest/bind placement or skin weights.
		reparent_rest(find("hand_l"),find("lowerarm_l"))
		for digit in ["thumb","index","middle","ring","pinky"]: reparent_rest(find(digit+"_01_l"),find("hand_l"))
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var label := str(mesh.name).to_lower()+" "+str(mesh.mesh.resource_name).to_lower()
		for surface in range(mesh.mesh.get_surface_count()):
			var material: Material = mesh.get_active_material(surface)
			if material != null: label += " "+material.resource_name.to_lower()
			if role == "father" and material is StandardMaterial3D and material.metallic_texture == null:
				# Several solid cloth materials omit metallicFactor (glTF default
				# is 1). Treat cloth/skin as dielectric instead of black metal.
				var corrected := material.duplicate() as StandardMaterial3D
				corrected.metallic = .55 if "armor" in material.resource_name.to_lower() else 0.0
				corrected.roughness = maxf(corrected.roughness,.55)
				mesh.set_surface_override_material(surface,corrected)
		if (role == "warden_orc" and ("axe" in label or "07_-_default" in label)) or (role == "mist" and "katana" in label) or (role == "storm" and "weapon" in label): mesh.hide()
	var lo := Vector3(calibration.min[0],calibration.min[1],calibration.min[2])
	var hi := Vector3(calibration.max[0],calibration.max[1],calibration.max[2])
	var fit := 2.4 / maxf(hi.y-lo.y,.01)
	model.scale *= fit
	model.position = Vector3(-(lo.x+hi.x)*.5,-lo.y,-(lo.z+hi.z)*.5)*fit
	# Clavicle heads can coincide at the sternum. Upper-arm sockets disambiguate
	# facing reliably on the newly constructed rigs as well as native rigs.
	var left := actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("L_arm_")).origin))
	var right := actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("R_arm_")).origin))
	if left.x > right.x: model.rotate_y(PI); model.position.x = -model.position.x; model.position.z = -model.position.z
	for canonical in profile.bones:
		var bone := find(canonical)
		var original := source.find_bone(canonical)
		if bone >= 0 and original >= 0: mapping[bone] = original
	for pair in [["upperarm","lowerarm"],["lowerarm","hand"],["thigh","calf"],["calf","foot"]]:
		for side in ["l","r"]:
			var first := find(pair[0]+"_"+side)
			var second := find(pair[1]+"_"+side)
			if first >= 0 and second >= 0: targets[first] = [second,source.find_bone(pair[1]+"_"+side)]
	var source_frame := actor.visual.global_transform.affine_inverse()*source.global_transform
	var target_frame := actor.visual.global_transform.affine_inverse()*target.global_transform
	for bone in mapping:
		source_rest[bone] = source_frame*source.get_bone_global_rest(mapping[bone])
		target_rest[bone] = target_frame*target.get_bone_global_rest(bone)
	for side in ["L","R"]:
		var hand := target.get_bone_global_rest(find(side+"_hand_"))
		var index := find(side+"_f1_")
		var middle := find(side+"_m1_")
		if index >= 0 and middle >= 0:
			var center := (target.get_bone_global_rest(index).origin+target.get_bone_global_rest(middle).origin)*.5
			palm_offsets[side] = hand.affine_inverse()*hand.origin.lerp(center,.5)
		else:
			var elbow := target.get_bone_global_rest(find(side+"_forarm_")).origin
			palm_offsets[side] = hand.basis.inverse()*(hand.origin-elbow)*.15
	source.skeleton_updated.connect(sync_pose)
	sync_pose()

func reparent_rest(bone: int, parent: int) -> void:
	if bone < 0 or parent < 0: return
	var global_rest := target.get_bone_global_rest(bone)
	var global_parent := target.get_bone_global_rest(parent)
	target.set_bone_parent(bone,parent)
	target.set_bone_rest(bone,global_parent.affine_inverse()*global_rest)
	target.reset_bone_pose(bone)

func sync_pose() -> void:
	if not pose_ready(): return
	super.sync_pose()
	if actor.weapon_controller != null and actor.weapon_controller.pose_active(): return
	if not unarmed or not is_instance_valid(target): return
	# Creature fists release the invisible sword grip. Strike anticipation/contact
	# follow the existing authoritative clock, without adding another damage loop.
	var impact := actor.attack_impact_left
	var strike := 0.0
	if actor.attack_left > 0: strike = exp(-pow(impact/.18,2))
	for side in ["L","R"]:
		var sign_ := -1.0 if side == "L" else 1.0
		var point := Vector3(sign_*.72,1.25,-.50) if role == "colossus" else Vector3(sign_*.48,1.5,-.15)
		if actor.attack_left > 0:
			var kind := actor.attack_kind
			var duration := maxf(actor.anim_player.current_animation_length,.01)
			var progress := clampf(actor.anim_player.current_animation_position/duration,0,1)
			if kind in ["sweep","spin","cross_cut"]:
				var angle := lerpf(-1.3,1.3,progress)
				point = Vector3(sin(angle)*.95,1.0,-cos(angle)*.95)
			elif kind in ["heavy","overhead_cut","ring_burst"]:
				point += Vector3(-sign_*.18,clampf(impact/.65,0,1)*.55,-strike*.78)
			else:
				var active: bool = (side == "R") == (actor.attack_serial % 2 == 0)
				if active: point += Vector3(-sign_*.22,strike*.1,-strike*.78)
		if actor.stagger_left > 0: point.y -= .55
		var goal := target.to_local(actor.visual.to_global(point))
		var hand := find(side+"_hand_")
		var pole := target.to_local(actor.visual.to_global(Vector3(sign_*.85,1.45,.22)))
		solve_chain(find(side+"_arm_"),find(side+"_forarm_"),hand,goal,pole)
