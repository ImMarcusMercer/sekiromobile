extends "res://scripts/samurai_base.gd"

# Native skinned boss presentation. Never changes Fighter timers or hit volumes.
const NAMES := {
	"HIP_": "Bip001-Pelvis_", "spine_": "Bip001-Spine_", "chest_": "Bip001-Spine3_",
	"neck_": "Bip001-Neck_", "head_": "Bip001-Head_", "headtop_": "FXDummy_Head_",
}
var polearm: Node3D
var native_lookup := {}
var hand_frames := {}

func find(prefix: String) -> int:
	var native: String = NAMES.get(prefix, prefix)
	for side in ["L", "R"]:
		var part := prefix.trim_prefix(side+"_")
		if part == prefix: continue
		var parts := {"shoulder_":"Clavicle_", "arm_":"UpperArm_", "forarm_":"Forearm_", "hand_":"Hand_", "leg_":"Thigh_", "knee_":"Calf_", "ankle_":"Foot_", "foot_":"Foot_", "f1_":"Finger1_", "m1_":"Finger2_"}
		if parts.has(part): native = "Bip001-"+side+"-"+parts[part]
	if native_lookup.has(native): return native_lookup[native]
	for bone in range(target.get_bone_count()):
		if str(target.get_bone_name(bone)).begins_with(native):
			native_lookup[native] = bone
			return bone
	native_lookup[native] = -1
	return -1

func apply_outfit_tint(_tint: Color) -> void:
	pass # Keep source materials for the compatibility study.

func create_skin_model() -> Node3D:
	# The default remains the live approved model. Isolated QA can override only
	# this factory to exercise the same retarget/IK code on a staged export.
	return load("res://assets/characters/boss_models/guardian/model.glb").instantiate()

func setup(fighter: Fighter) -> void:
	actor = fighter
	source = actor.base_character.skeleton
	sword_local = actor.katana_model.position
	# Keep the original live weapon node as a control, hide its old render only.
	for mesh in actor.base_character.find_children("*", "MeshInstance3D", true, false):
		if mesh == actor.flask_model: continue
		mesh.hide()
	var model := create_skin_model()
	model.name = "BridgeGuardianSkin"
	actor.base_character.add_child(model)
	target = model.find_children("*", "Skeleton3D", true, false)[0]
	# Source weapon is skinned with the body but is not the approved polearm.
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var material: Material = mesh.get_active_material(surface)
			if material != null and material.resource_name == "arin_weapon": mesh.hide()
	var top := target.to_global(target.get_bone_global_rest(find("headtop_")).origin)
	var foot := target.to_global(target.get_bone_global_rest(find("L_foot_")).origin)
	model.scale *= 2.35 / maxf(absf(actor.visual.to_local(top).y - actor.visual.to_local(foot).y), .01)
	var left := actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("L_shoulder_")).origin))
	var right := actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("R_shoulder_")).origin))
	if left.x > right.x: model.rotate_y(PI)
	foot = actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("L_foot_")).origin))
	model.position.y -= foot.y
	# Rendered rest-skin calibration, measured by review_bridge_skin.gd on this
	# exact source: ankle pivots are above soles. Precomputed values also work
	# on headless servers where skin baking has no rendering skeleton resource.
	model.scale *= .9469755
	model.position *= .9469755
	model.position.y += .228183
	bind("HIP_", "pelvis")
	bind("spine_", "spine_01", "chest_", "spine_03")
	bind("Bip001-Spine1_", "spine_02")
	bind("Bip001-Spine2_", "spine_03")
	bind("chest_", "spine_03", "neck_", "neck_01")
	bind("neck_", "neck_01", "head_", "Head")
	bind("head_", "Head")
	for side in ["L", "R"]:
		var suffix: String = side.to_lower()
		bind(side+"_shoulder_", "clavicle_"+suffix, side+"_arm_", "upperarm_"+suffix)
		bind(side+"_arm_", "upperarm_"+suffix, side+"_forarm_", "lowerarm_"+suffix)
		bind(side+"_forarm_", "lowerarm_"+suffix, side+"_hand_", "hand_"+suffix)
		bind(side+"_hand_", "hand_"+suffix)
		bind(side+"_leg_", "thigh_"+suffix, side+"_knee_", "calf_"+suffix)
		bind(side+"_knee_", "calf_"+suffix, side+"_ankle_", "foot_"+suffix)
		bind(side+"_ankle_", "foot_"+suffix)
		# Native hand has thumb and two grouped fingers, not five fingers.
		for pair in [["0", "thumb"], ["1", "index"], ["2", "middle"]]:
			bind("Bip001-"+side+"-Finger"+pair[0]+"_", pair[1]+"_01_"+suffix)
			bind("Bip001-"+side+"-Finger"+pair[0]+"1_", pair[1]+"_02_"+suffix)
		bind(side+"_Cloth01_", "thigh_"+suffix)
	var source_frame := actor.visual.global_transform.affine_inverse() * source.global_transform
	var target_frame := actor.visual.global_transform.affine_inverse() * target.global_transform
	for bone in mapping:
		source_rest[bone] = source_frame * source.get_bone_global_rest(mapping[bone])
		target_rest[bone] = target_frame * target.get_bone_global_rest(bone)
	for side in ["L", "R"]:
		var hand := target.get_bone_global_rest(find(side+"_hand_"))
		var knuckles := (target.get_bone_global_rest(find(side+"_f1_")).origin + target.get_bone_global_rest(find(side+"_m1_")).origin) * .5
		palm_offsets[side] = hand.affine_inverse() * hand.origin.lerp(knuckles, .5)
		var index := hand.affine_inverse() * target.get_bone_global_rest(find(side+"_f1_")).origin
		var middle := hand.affine_inverse() * target.get_bone_global_rest(find(side+"_m1_")).origin
		var across := (middle-index).normalized()
		var along: Vector3 = palm_offsets[side].normalized()
		hand_frames[side] = Basis(across,along,across.cross(along)).orthonormalized()
	# Original project polearm; visual reach is fitted to the old blade controls.
	polearm = load("res://assets/weapons/oath/last_oath_polearm.glb").instantiate()
	polearm.name = "BridgePolearm"
	actor.katana_model.add_child(polearm)
	var grip := actor.katana_model.transform.affine_inverse() * Vector3.ZERO
	var native_tip := Vector3(.155,2.04,0)
	var controlled_tip := Vector3(.49,.025,0) - grip
	polearm.transform = Transform3D(Basis(Quaternion(native_tip.normalized(),controlled_tip.normalized())).scaled(Vector3.ONE*controlled_tip.length()/native_tip.length()),grip)
	source.skeleton_updated.connect(sync_pose)
	sync_pose()

func sync_pose() -> void:
	if not pose_ready(): return
	super.sync_pose()
	if actor.weapon_controller != null and actor.weapon_controller.pose_active(): return
	if not is_instance_valid(target): return
	# Support the polearm shaft with a second hand in routine combat/locomotion.
	# Reaction/death clips retain their authored release instead of pinning hands.
	if actor.anim_player.assigned_animation in ["hit", "stagger", "stagger_recover", "deathblow_victim", "deathblow"]: return
	var right_palm := source.to_global(source.get_bone_global_pose(source.find_bone("hand_r")) * BaseCharacterPose.PALM)
	fit_hand("R", right_palm)
	var hand := find("L_hand_")
	var basis := grip_basis("L",right_palm + polearm.global_basis.y.normalized() * .24)
	var wanted := right_palm + polearm.global_basis.y.normalized() * .24
	# Permit a small, continuous support-hand slide along the shaft to fit the
	# shorter native arm. Keep limb lengths and the authoritative weapon fixed.
	var root := target.get_bone_global_pose(find("L_arm_")).origin
	var reach := target.get_bone_global_rest(find("L_arm_")).origin.distance_to(target.get_bone_global_rest(find("L_forarm_")).origin) + target.get_bone_global_rest(find("L_forarm_")).origin.distance_to(target.get_bone_global_rest(hand).origin)
	var cost := INF
	for separation in [.24, .20, .16, .12, -.12, -.16, -.20, -.24]:
		var candidate: Vector3 = right_palm + polearm.global_basis.y.normalized() * separation
		var candidate_wrist: Vector3 = target.to_local(candidate) - basis * palm_offsets["L"]
		var candidate_cost: float = maxf(0.0, candidate_wrist.distance_to(root) - reach + .002) * 100.0 + absf(separation - .24)
		if candidate_cost < cost: cost = candidate_cost; wanted = candidate
	fit_hand("L",wanted)

func grip_basis(side: String, wanted: Vector3) -> Basis:
	var row := -polearm.global_basis.y.normalized()
	var elbow := target.to_global(target.get_bone_global_pose(find(side+"_forarm_")).origin)
	var along := wanted - elbow
	along -= row * along.dot(row)
	if along.length_squared() < .0001:
		along = actor.visual.global_basis.z - row * actor.visual.global_basis.z.dot(row)
	if along.length_squared() < .0001: along = row.cross(Vector3.RIGHT)
	along = along.normalized()
	var world := Basis(row,along,row.cross(along)).orthonormalized() * (hand_frames[side] as Basis).inverse()
	return target.global_basis.orthonormalized().inverse() * world

func fit_hand(side: String, wanted: Vector3) -> void:
	var hand := find(side+"_hand_")
	var basis := grip_basis(side,wanted)
	var wrist: Vector3 = target.to_local(wanted) - basis * palm_offsets[side]
	var pole := target.to_local(source.to_global(source.get_bone_global_pose(source.find_bone("lowerarm_"+side.to_lower())).origin))
	solve_chain(find(side+"_arm_"),find(side+"_forarm_"),hand,wrist,pole)
	var endpoint := target.get_bone_global_pose(hand)
	endpoint.basis = basis
	target.set_bone_global_pose(hand,endpoint)
	hand_errors[side] = target.to_global(endpoint * palm_offsets[side]).distance_to(wanted)
	# Curl the native grouped finger chains in their own anatomical frame.
	# Transferring five independent source-finger orientations is inappropriate.
	var hand_rest := target.get_bone_global_rest(hand)
	for digit in ["1", "2", "0"]:
		for segment in ["", "1"]:
			var bone := find("Bip001-"+side+"-Finger"+digit+segment+"_")
			var bone_rest := target.get_bone_global_rest(bone)
			var axis: Vector3 = bone_rest.basis.inverse() * hand_rest.basis * (hand_frames[side] as Basis).x
			var curl := -1.15 if segment.is_empty() else -1.35
			if digit == "0": curl = -.8
			if side == "L": curl = -curl
			target.set_bone_pose_rotation(bone,(target.get_bone_rest(bone).basis * Basis(axis.normalized(),curl)).get_rotation_quaternion())
