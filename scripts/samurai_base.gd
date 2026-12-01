extends Node

# Samurai skin follows the existing control rig; combat state stays in Fighter.
var actor: Fighter
var source: Skeleton3D
var target: Skeleton3D
var mapping := {}
var targets := {}
var source_rest := {}
var target_rest := {}
var sword_local := Vector3.ZERO
var palm_offsets := {}
var hand_errors := {}
var bend_axes := {}
var supplied_katana: MeshInstance3D
var player_anatomy := false
var foot_alignment := {}
var native_fingers := {}

func apply_outfit_tint(tint: Color) -> void:
	var model := actor.base_character.get_node("SamuraiModel")
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var original: Material = mesh.get_active_material(surface)
			if original is StandardMaterial3D and "neiyi" in original.resource_name:
				var material := original.duplicate() as StandardMaterial3D
				material.albedo_color = tint
				mesh.set_surface_override_material(surface, material)

static func apply(fighter: Fighter) -> void:
	var adapter = load("res://scripts/samurai_base.gd").new()
	adapter.name = "SamuraiSecondBase"
	fighter.base_character.add_child(adapter)
	adapter.setup(fighter)

func find(prefix: String) -> int:
	for bone in range(target.get_bone_count()):
		if str(target.get_bone_name(bone)).begins_with(prefix): return bone
	return -1

func bind(prefix: String, original: String, next_prefix := "", next_original := "") -> void:
	var bone := find(prefix)
	var original_bone := source.find_bone(original)
	if bone < 0 or original_bone < 0: return
	mapping[bone] = original_bone
	if not next_prefix.is_empty(): targets[bone] = [find(next_prefix), source.find_bone(next_original)]

func setup(fighter: Fighter) -> void:
	actor = fighter
	player_anatomy = actor.is_player
	source = actor.base_character.skeleton
	sword_local = actor.katana_model.position
	# Preserve all live weapon/control nodes; hide only the old skin and outfit.
	for mesh in actor.base_character.find_children("*", "MeshInstance3D", true, false):
		if actor.katana_model.is_ancestor_of(mesh) or mesh == actor.flask_model: continue
		var sheath := source.find_child("ScabbardBack", true, false)
		if sheath != null and sheath.is_ancestor_of(mesh): continue
		mesh.hide()
	var model := load("res://assets/characters/samurai/samurai_runtime.glb").instantiate() as Node3D
	model.name = "SamuraiModel"
	actor.base_character.add_child(model)
	target = model.find_children("*", "Skeleton3D", true, false)[0]
	# Reuse one supplied katana on the live weapon mount. The other source copy
	# is identical; no separate sheath mesh exists, so retain ScabbardBack.
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == "pCylinder21_2_initialShadingGroup_0": supplied_katana = mesh
	assert(supplied_katana != null, "Prepared Samurai must contain its katana")
	for child in actor.katana_model.get_children():
		if child is Node3D: child.hide()
	supplied_katana.reparent(actor.katana_model, false)
	supplied_katana.name = "SuppliedSamuraiKatana"
	supplied_katana.transform = Transform3D.IDENTITY
	# Native hilt center is x=-12, y=2; blade points +X. Keep the existing
	# palm and tip controls, without changing the weapon root or melee resolver.
	var grip := actor.katana_model.transform.affine_inverse() * Vector3.ZERO
	var weapon_scale := (.49 - grip.x) / (83.87596893310547 + 12.0)
	supplied_katana.scale = Vector3.ONE * weapon_scale
	supplied_katana.position = grip - Vector3(-12, 2, 0) * weapon_scale
	var top := target.to_global(target.get_bone_global_rest(find("headtop_")).origin)
	var foot := target.to_global(target.get_bone_global_rest(find("L_foot_")).origin)
	var height := absf(actor.visual.to_local(top).y - actor.visual.to_local(foot).y)
	model.scale *= 2.35 / maxf(height, .01)
	var left := actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("L_shoulder_")).origin))
	var right := actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("R_shoulder_")).origin))
	if left.x > right.x: model.rotate_y(PI)
	foot = actor.visual.to_local(target.to_global(target.get_bone_global_rest(find("L_foot_")).origin))
	model.position.y -= foot.y
	bind("HIP_", "pelvis")
	bind("spine_", "spine_01", "chest_", "spine_03")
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
		for pair in [["f","index"],["m","middle"],["r","ring"],["l","pinky"],["t","thumb"]]:
			for segment in range(1,4):
				var tag: String = str(pair[0]) + (str(segment) if pair[0] != "t" else ("" if segment == 1 else str(segment-1)))
				bind(side+"_"+tag+"_", str(pair[1])+"_0"+str(segment)+"_"+suffix)
				var finger_bone:=find(side+"_"+tag+"_")
				if finger_bone>=0:native_fingers[finger_bone]=[side,str(pair[1]),segment]
	var source_frame := actor.visual.global_transform.affine_inverse() * source.global_transform
	var target_frame := actor.visual.global_transform.affine_inverse() * target.global_transform
	for bone in mapping:
		source_rest[bone] = source_frame * source.get_bone_global_rest(mapping[bone])
		target_rest[bone] = target_frame * target.get_bone_global_rest(bone)
	for side in ["L", "R"]:
		var hand := target.get_bone_global_rest(find(side+"_hand_"))
		var knuckles := (target.get_bone_global_rest(find(side+"_f1_")).origin + target.get_bone_global_rest(find(side+"_m1_")).origin) * .5
		palm_offsets[side] = hand.affine_inverse() * hand.origin.lerp(knuckles, .5)
		var ankle: Transform3D = target_rest[find(side+"_ankle_")]
		var toe := target_frame * target.get_bone_global_rest(find(side+"_foot_"))
		var forward := toe.origin-ankle.origin
		forward.y = 0
		var neutral_forward := Vector3(-.04 if side == "L" else .04,0,-1).normalized()
		foot_alignment[side] = Basis(Quaternion(forward.normalized(),neutral_forward))*ankle.basis if forward.length_squared() > .0001 else ankle.basis
	source.skeleton_updated.connect(sync_pose)
	sync_pose()

func pose_ready() -> bool:
	return is_inside_tree() and is_instance_valid(actor) and actor.is_inside_tree() and is_instance_valid(source) and source.is_inside_tree() and is_instance_valid(target) and target.is_inside_tree()

func _exit_tree() -> void:
	if is_instance_valid(source) and source.skeleton_updated.is_connected(sync_pose):
		source.skeleton_updated.disconnect(sync_pose)

func sync_pose() -> void:
	if not pose_ready(): return
	var source_frame := actor.visual.global_transform.affine_inverse() * source.global_transform
	var target_frame := actor.visual.global_transform.affine_inverse() * target.global_transform
	target.reset_bone_poses()
	for bone in range(target.get_bone_count()):
		if not mapping.has(bone): continue
		if player_anatomy and native_fingers.has(bone):continue
		# Native clavicles also carry the sleeve and sode branches. Aiming them
		# along the other rig's shoulder offsets twists the armor off the socket.
		if player_anatomy and bone in [find("L_shoulder_"),find("R_shoulder_")]:continue
		var pose: Transform3D = source_frame * source.get_bone_global_pose(mapping[bone])
		var rest: Transform3D = target_rest[bone]
		var rotation: Basis = pose.basis.orthonormalized() * source_rest[bone].basis.orthonormalized().inverse() * rest.basis.orthonormalized()
		if targets.has(bone):
			var next: Array = targets[bone]
			if next[0] >= 0 and next[1] >= 0:
				var from: Vector3 = (target_frame * target.get_bone_global_rest(next[0])).origin - rest.origin
				var to: Vector3 = (source_frame * source.get_bone_global_pose(next[1])).origin - pose.origin
				if from.length() > .001 and to.length() > .001:
					rotation = Basis(Quaternion(from.normalized(), to.normalized())) * rest.basis.orthonormalized()
		var current := target_frame * target.get_bone_global_pose(bone)
		if bone == find("HIP_"): current.origin = rest.origin + pose.origin - source_rest[bone].origin
		# Preserve native bone scale as well as scene scale. Some supplied rigs
		# carry unit conversion inside bones; replacing it stretches the skin.
		current.basis = rotation * rest.basis.orthonormalized().inverse() * rest.basis
		target.set_bone_global_pose(bone, target_frame.affine_inverse() * current)
	# IK aligns the visible hands to the existing grip, rather than moving the
	# rendered weapon away from the authoritative animation/control path.
	for side in ["L", "R"]:
		var suffix: String = side.to_lower()
		var hand := find(side+"_hand_")
		var source_hand := source.find_bone("hand_"+suffix)
		var wanted := source.to_global(source.get_bone_global_pose(source_hand) * BaseCharacterPose.PALM)
		var basis := target.get_bone_global_pose(hand).basis
		var wrist: Vector3 = target.to_local(wanted) - basis * palm_offsets[side]
		var pole := target.to_local(source.to_global(source.get_bone_global_pose(source.find_bone("lowerarm_"+suffix)).origin))
		if player_anatomy and (actor.art_preparing or (actor.attack_left > 0 and actor.attack_kind in ["art_one_mind","art_one_mind_finish","art_mortal_draw"])):
			# The native armored chest projects farther than the source body.
			# Keep its elbow outside/front while retaining the exact grip goal.
			pole += target.global_basis.inverse()*actor.visual.global_basis*Vector3(-.15 if side=="L" else .15,0,-.18)
		solve_chain(find(side+"_arm_"), find(side+"_forarm_"), hand, wrist, pole)
		var endpoint := target.get_bone_global_pose(hand)
		endpoint.basis = basis
		target.set_bone_global_pose(hand, endpoint)
		hand_errors[side] = target.to_global(endpoint * palm_offsets[side]).distance_to(wanted)
		if player_anatomy: align_shoulder_guard(side)
		var ankle := find(side+"_ankle_")
		var source_foot := source.find_bone("foot_"+suffix)
		var foot_pose := target.get_bone_global_pose(ankle)
		var source_foot_pose := source_frame * source.get_bone_global_pose(source_foot)
		var goal: Vector3 = (target_rest[ankle] as Transform3D).origin + source_foot_pose.origin - (source_rest[ankle] as Transform3D).origin
		var knee := target.to_local(source.to_global(source.get_bone_global_pose(source.find_bone("calf_"+suffix)).origin))
		if player_anatomy:
			# The source asset's bind pose has staggered, widely turned-out feet.
			# Preserve its anatomy and boot height, but follow the shared planted
			# foot positions rather than adding that bind-pose stagger every step.
			var native_rest: Transform3D = target_rest[ankle]
			var gameplay_rest: Transform3D = source_rest[ankle]
			goal = source_foot_pose.origin+Vector3.UP*(native_rest.origin.y-gameplay_rest.origin.y)
			var hip_local: Vector3 = (target_frame*target.get_bone_global_pose(find(side+"_leg_"))).origin
			knee = target_frame.affine_inverse()*Vector3(hip_local.x,.55,-1.0)
			var delta_basis := source_foot_pose.basis.orthonormalized()*gameplay_rest.basis.orthonormalized().inverse()
			foot_pose.basis = target_frame.basis.inverse()*delta_basis*(foot_alignment[side] as Basis)
		solve_chain(find(side+"_leg_"), find(side+"_knee_"), ankle, target_frame.affine_inverse() * goal, knee)
		endpoint = target.get_bone_global_pose(ankle)
		endpoint.basis = foot_pose.basis
		target.set_bone_global_pose(ankle, endpoint)
	actor.katana_model.position = sword_local

func align_shoulder_guard(side: String) -> void:
	var shoulder := find(side+"_shoulder_")
	var upper := find(side+"_arm_")
	var guard := find(side+"_armojian_")
	if guard < 0: return
	var socket := target.get_bone_global_pose(shoulder)
	var inherited := socket * target.get_bone_global_rest(shoulder).affine_inverse()
	var arm_bind := inherited * target.get_bone_global_rest(upper)
	var arm := target.get_bone_global_pose(upper)
	var swing := (arm.basis.orthonormalized()*arm_bind.basis.orthonormalized().inverse()).get_rotation_quaternion()
	# The laced plate rises with the sleeve, while retaining its native hinge.
	var follow := Basis(Quaternion.IDENTITY.slerp(swing,.55))
	var plate := inherited * target.get_bone_global_rest(guard)
	plate.origin = arm.origin + follow*(plate.origin-arm_bind.origin)
	plate.basis = follow*plate.basis
	target.set_bone_global_pose(guard,plate)

func solve_chain(upper: int, lower: int, end: int, goal: Vector3, pole: Vector3) -> void:
	var root := target.get_bone_global_pose(upper)
	var length_a := target.get_bone_global_rest(upper).origin.distance_to(target.get_bone_global_rest(lower).origin)
	var length_b := target.get_bone_global_rest(lower).origin.distance_to(target.get_bone_global_rest(end).origin)
	var offset := goal - root.origin
	if upper in [find("L_arm_"), find("R_arm_")] and offset.length() > length_a + length_b - .001:
		# Reach by rotating the native clavicle, never translating its joint
		# away from the chest (which separates the sleeve and breastplate).
		var clavicle := target.get_bone_parent(upper)
		var socket := target.get_bone_global_pose(clavicle)
		if player_anatomy:
			var lever := root.origin-socket.origin
			var desired := goal-socket.origin
			var reach_swing := Quaternion(lever.normalized(),desired.normalized())
			var maximum := minf(1.0,1.20/maxf(reach_swing.get_angle(),.0001))
			var minimum := 0.0
			# Use only the swing needed to reach, rather than a full shrug.
			for iteration in range(12):
				var amount := (minimum+maximum)*.5
				var rotated := Quaternion.IDENTITY.slerp(reach_swing,amount)*lever
				if (desired-rotated).length()>length_a+length_b-.002: minimum=amount
				else: maximum=amount
			socket.basis = Basis(Quaternion.IDENTITY.slerp(reach_swing,maximum))*socket.basis
		else:
			var limit := .11 / maxf(target.global_basis.get_scale().y,.0001)
			socket.origin += offset.normalized()*minf(limit,offset.length()-length_a-length_b+.002)
		target.set_bone_global_pose(clavicle, socket)
		root = target.get_bone_global_pose(upper)
		offset = goal - root.origin
	if offset.length() < .001: return
	var direction := offset.normalized()
	var distance := clampf(offset.length(), absf(length_a-length_b)+.001, length_a+length_b-.001)
	var bend := pole - root.origin
	bend -= direction * bend.dot(direction)
	if bend.length_squared() < .0001:
		bend = bend_axes.get(upper, Vector3.UP)
		bend -= direction * bend.dot(direction)
	if bend.length_squared() < .0001: bend = direction.cross(Vector3.RIGHT if absf(direction.x) < .9 else Vector3.UP)
	bend = bend.normalized()
	bend_axes[upper] = bend
	var along := (length_a*length_a-length_b*length_b+distance*distance)/(2*distance)
	var elbow := root.origin + direction*along + bend*sqrt(maxf(0, length_a*length_a-along*along))
	var before := (target.get_bone_global_pose(lower).origin-root.origin).normalized()
	root.basis = Basis(Quaternion(before, (elbow-root.origin).normalized())) * root.basis
	target.set_bone_global_pose(upper, root)
	var forearm := target.get_bone_global_pose(lower)
	before = (target.get_bone_global_pose(end).origin-forearm.origin).normalized()
	var desired := (root.origin+direction*distance-forearm.origin).normalized()
	if desired.length_squared() > .5:
		forearm.basis = Basis(Quaternion(before, desired)) * forearm.basis
		target.set_bone_global_pose(lower, forearm)
