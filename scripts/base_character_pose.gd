class_name BaseCharacterPose
extends SkeletonModifier3D

# The imported CC0 body remains intact. Existing editable animation controls
# drive this skeletal pose layer, so hit timing stays in Fighter/CombatRules.
var fighter: Fighter
var controls: Node3D
var rig: Skeleton3D
var rest: Array[Transform3D] = []
var bone_ids := {}
var foot_offsets := {}
var last_pose := {}
var blended_pose: Array[Transform3D] = []
var guard_blend := 0.0
var portrait_head_turn := 0.0
var portrait_head_pitch := 0.0
var portrait_raised_elbow := false
var gait_phase := 0.0
var motion_blend := 0.0
var previous_velocity := Vector3.ZERO
var lean := Vector3.ZERO
var contact_points := {}
var previous_cycles := {}
var last_location := Vector3.ZERO
const RIGHT_GRIP := Basis(Vector3(0, 0, -1), Vector3.LEFT, Vector3.UP)
const LEFT_GRIP := Basis(Vector3(0, 0, 1), Vector3.RIGHT, Vector3.UP)
const PALM := Vector3(0, 0.06, 0)

func setup(owner_fighter: Fighter, source: Skeleton3D) -> void:
	fighter = owner_fighter
	controls = fighter.visual
	rig = source
	for index in range(rig.get_bone_count()):
		rest.append(rig.get_bone_global_rest(index))
		bone_ids[rig.get_bone_name(index)] = index
	for side in ["l", "r"]:
		var control := controls.get_node("LeftBoot" if side == "l" else "RightBoot") as Node3D
		var foot: Transform3D = rest[bone_ids["foot_" + side]]
		foot_offsets[side] = controls.to_local(rig.to_global(foot.origin)) - control.position

func reset_blend() -> void:
	blended_pose.clear()
	guard_blend = 0.0
	contact_points.clear()
	previous_cycles.clear()
	gait_phase = 0.0
	motion_blend = 0.0

func _process_modification() -> void:
	apply_pose()

func apply_pose() -> void:
	if not is_instance_valid(fighter) or rig == null or rest.is_empty(): return
	rig.reset_bone_poses()
	var body := controls.get_node("UpperBody") as Node3D
	var clip := fighter.anim_player.assigned_animation
	var walking := clip in ["walk", "guard_walk"]
	var dashing := clip == "dash"
	var delta := get_process_delta_time()
	var guarding := fighter.guarding or clip in ["block", "guard_walk", "deflect", "parry", "block_hit"]
	guard_blend = lerpf(guard_blend, 1.0 if guarding else 0.0, 1.0 - exp(-24.0 * delta))
	var phase := fighter.anim_player.current_animation_position / maxf(0.001, fighter.anim_player.current_animation_length) * TAU if walking else 0.0
	var speed := Vector2(fighter.velocity.x, fighter.velocity.z).length()
	var moving := walking and speed > 0.15 and fighter.is_on_floor() and fighter.is_physics_processing()
	motion_blend = lerpf(motion_blend, clampf(speed / Fighter.MOVE_SPEED, 0, 1) if walking else 0.0, 1.0 - exp(-12.0 * delta))
	if moving:
		# A complete gait cycle covers two strides. Distance, not clip time,
		# controls cadence so slow circling does not play a full-speed run.
		gait_phase += speed * delta / (1.50 if guarding else 1.90) * TAU
		phase = gait_phase
	if fighter.global_position.distance_to(last_location) > 2.0:
		contact_points.clear()
		previous_cycles.clear()
	last_location = fighter.global_position
	if not moving:
		contact_points.clear()
		previous_cycles.clear()
	var stride := (0.29 if guarding else 0.46) * (maxf(0.45, motion_blend) if moving else 1.0)
	var local_velocity := controls.global_basis.inverse() * Vector3(fighter.velocity.x, 0, fighter.velocity.z)
	var acceleration := (local_velocity - previous_velocity) / maxf(delta, 0.001)
	previous_velocity = local_velocity
	var desired_lean := Vector3(clampf(-local_velocity.z * 0.025 - acceleration.z * 0.0015, -0.13, 0.17), 0, clampf(-local_velocity.x * 0.025, -0.12, 0.12)) if walking or dashing else Vector3.ZERO
	lean = lean.lerp(desired_lean, 1.0 - exp(-10.0 * delta))
	var travel := controls.global_basis.inverse() * Vector3(fighter.velocity.x, 0, fighter.velocity.z)
	if travel.length_squared() < 0.01: travel = Vector3.FORWARD
	travel = travel.normalized()
	var source_to_game := rig.global_basis.orthonormalized().inverse() * controls.global_basis.orthonormalized()
	var spinning := clip.ends_with("spin") or clip == "art_whirlwind"
	var turn := body.rotation.y if spinning else 0.0
	if spinning:
		var root_pose: Transform3D = rest[bone_ids.root]
		root_pose.basis = Basis(Vector3.UP, turn) * root_pose.basis
		set_global(bone_ids.root, root_pose)
	var pelvis := rig.get_bone_global_pose(bone_ids.pelvis)
	var body_shift := body.global_position - controls.to_global(Vector3(0, 1, 0))
	pelvis.origin += rig.global_basis.inverse() * body_shift
	var hip_offset := Vector3(0, -0.045 - guard_blend * 0.10, 0)
	if walking:
		hip_offset += Vector3(sin(phase) * 0.035, -absf(sin(phase)) * 0.025, 0)
	pelvis.origin += rig.global_basis.inverse() * controls.global_basis * hip_offset
	var hip_twist := sin(phase) * 0.075 if walking else torso_hip_turn(body.rotation.y, spinning)
	pelvis.basis = source_to_game * Basis(Vector3.UP, hip_twist) * source_to_game.inverse() * pelvis.basis
	set_global(bone_ids.pelvis, pelvis)
	var spine := rig.get_bone_global_pose(bone_ids.spine_01)
	var torso_rotation := body.rotation
	if spinning: torso_rotation.y = 0
	torso_rotation = torso_rotation.lerp(Vector3(0.06, -0.25, 0.025), guard_blend)
	torso_rotation += lean
	if walking: torso_rotation.y -= sin(phase) * 0.08
	# Divide rotation across the spine instead of hinging the entire ribcage
	# at one vertebra. The shoulders lead, hips follow, head stabilizes.
	var upper_rotation := torso_rotation * 0.38
	torso_rotation *= 0.62
	spine.basis = source_to_game * Basis.from_euler(torso_rotation) * source_to_game.inverse() * spine.basis
	set_global(bone_ids.spine_01, spine)
	var chest := rig.get_bone_global_pose(bone_ids.spine_03)
	chest.basis = source_to_game * Basis.from_euler(upper_rotation) * source_to_game.inverse() * chest.basis
	set_global(bone_ids.spine_03, chest)
	if is_zero_approx(portrait_head_turn):
		var head := rig.get_bone_global_pose(bone_ids.Head)
		var head_rotation := Vector3(-lean.x * 0.6, -torso_rotation.y * 0.45, -lean.z * 0.6)
		head.basis = source_to_game * Basis.from_euler(head_rotation) * source_to_game.inverse() * head.basis
		set_global(bone_ids.Head, head)
	if not is_zero_approx(portrait_head_turn):
		var head := rig.get_bone_global_pose(bone_ids.Head)
		head.basis = source_to_game * Basis.from_euler(Vector3(portrait_head_pitch, portrait_head_turn, 0)) * source_to_game.inverse() * head.basis
		set_global(bone_ids.Head, head)
	var grip_local := controls.to_local(fighter.sword_pivot.global_position)
	grip_local.x *= 0.65
	var grip := controls.to_global(grip_local)
	var weapon_basis := rig.global_basis.orthonormalized().inverse() * fighter.sword_pivot.global_basis.orthonormalized()
	# A two-handed guard in front of the chest, with the blade above the face.
	grip = grip.lerp(controls.to_global(Vector3(0.28, 1.98, -0.40)), guard_blend)
	var guard_reaction := 0.0
	if clip in ["deflect", "parry", "block_hit", "art_reversal"]:
		var reaction_phase := clampf(fighter.anim_player.current_animation_position / maxf(0.001, fighter.anim_player.current_animation_length),0,1)
		guard_reaction = sin(reaction_phase * PI) * (-0.16 if clip == "block_hit" else 0.22)
		grip += controls.global_basis * Vector3(guard_reaction * 0.12,guard_reaction * 0.18,guard_reaction * 0.20)
	var guard_basis := source_to_game * Basis.from_euler(Vector3(-0.08 + guard_reaction, guard_reaction * 0.3, 1.32 - guard_reaction))
	weapon_basis = weapon_basis.slerp(guard_basis, guard_blend)
	var right_basis := weapon_basis * RIGHT_GRIP
	var right_target := rig.to_local(grip) - right_basis * PALM
	var right_pole := rig.to_local(body.to_global(Vector3(0.75, 0.15, 0.2)).lerp(controls.to_global(Vector3(0.76, 1.75, -0.10)), guard_blend))
	if portrait_raised_elbow: right_pole = rig.to_local(controls.to_global(Vector3(0.82,2.20,0.20)))
	solve_limb("upperarm_r", "lowerarm_r", "hand_r", right_target, right_pole, right_basis)
	var left_basis := weapon_basis * LEFT_GRIP
	var left_target: Vector3
	if fighter.healing_left > 0 or clip == "heal":
		left_target = rig.to_local(controls.to_global(Vector3(-0.10, 2.0, -0.23)))
		left_basis = source_to_game * Basis.from_euler(Vector3(0.3, 0, 0)) * LEFT_GRIP
	elif fighter.combat_locked and clip == "deathblow":
		left_target = rig.to_local(body.to_global(Vector3(-0.2, 0.55, -0.72)))
	elif guard_blend > 0.1 or fighter.light_pending or fighter.attack_left > 0:
		left_target = rig.to_local(grip) + weapon_basis * Vector3(0, -0.17, 0) - left_basis * PALM
	else:
		var free_hand := Vector3(-0.34, 0.16, 0.04)
		if walking: free_hand += Vector3(-travel.x * sin(phase) * 0.09, sin(phase) * 0.04, sin(phase) * 0.24)
		if dashing: free_hand += Vector3(-0.16, 0.15, 0.24)
		left_target = rig.to_local(body.to_global(free_hand))
		left_basis = source_to_game * Basis(Vector3.FORWARD, Vector3.DOWN, Vector3.LEFT)
	var left_pole := rig.to_local(body.to_global(Vector3(-0.75, 0.15, 0.2)).lerp(controls.to_global(Vector3(-0.42, 1.65, -0.20)), guard_blend))
	solve_limb("upperarm_l", "lowerarm_l", "hand_l", left_target, left_pole, left_basis)
	for side in ["l", "r"]:
		var label := "Left" if side == "l" else "Right"
		var boot := controls.get_node(label + "Boot") as Node3D
		var thigh := controls.get_node(label + "Trouser") as Node3D
		var target: Vector3 = boot.position + foot_offsets[side]
		target.z += thigh.position.z
		var kneel_amount := clampf(-thigh.rotation.x / 1.15, 0, 1) if clip in ["stagger", "stagger_recover"] else 0.0
		var kneeling := kneel_amount > 0.0
		var foot_pitch := 0.0
		if kneeling:
			target.z += 0.42 * kneel_amount
		elif walking:
			# Ground contact occupies 60% of each step; the return arc lifts toes.
			var cycle := fposmod(phase / TAU + (0.5 if side == "r" else 0.0), 1.0)
			var progress := cycle / 0.6 if cycle < 0.6 else (cycle - 0.6) / 0.4
			var distance := lerpf(stride, -stride, progress) if cycle < 0.6 else lerpf(-stride, stride, smoothstep(0, 1, progress))
			target += travel * distance
			if cycle >= 0.6:
				target.y += sin(progress * PI) * (0.14 if guarding else 0.22)
				foot_pitch = sin(progress * TAU) * 0.28
			else:
				foot_pitch = lerpf(-0.10, 0.20, progress)
			if moving:
				var desired_contact := controls.to_global(target)
				var previous: float = previous_cycles.get(side, 1.0)
				if cycle < 0.6:
					if previous >= 0.6 or not contact_points.has(side):
						contact_points[side] = ground_contact(desired_contact)
					var planted: Vector3 = contact_points[side]
					# Release a planted foot if a collision/root turn would overextend it.
					if planted.distance_to(desired_contact) < 0.65:
						target = controls.to_local(planted)
					else: contact_points[side] = ground_contact(desired_contact)
				previous_cycles[side] = cycle
		elif clip == "jump" or (not fighter.is_on_floor() and fighter.is_physics_processing() and not fighter.combat_locked):
			var tuck := clampf(fighter.velocity.y / Fighter.JUMP_SPEED, 0, 1)
			target.y += (0.24 if side == "l" else 0.12) * tuck
			target.z += (0.22 if side == "l" else -0.14) * tuck
			foot_pitch = -0.3 * tuck
		elif dashing:
			var dash_travel := controls.global_basis.inverse() * fighter.dash_direction
			if dash_travel.length_squared() < 0.1: dash_travel = Vector3.FORWARD
			var dash_phase := clampf(fighter.anim_player.current_animation_position / CombatRules.DASH_DURATION, 0, 1)
			target += dash_travel * sin(dash_phase * PI) * (0.42 if side == "l" else -0.38)
			if side == "r": target.y += sin(dash_phase * PI) * 0.12
		else:
			target.z += sin(thigh.rotation.x) * 0.35
			target.y += maxf(0, -sin(thigh.rotation.x)) * 0.09
		target.x += (-0.08 if side == "l" else 0.08) * guard_blend * (1 - kneel_amount)
		target.z += (-0.25 if side == "l" else 0.18) * guard_blend * (1 - kneel_amount)
		if spinning: target = Basis(Vector3.UP, turn) * target
		var pole := controls.to_global(Vector3(-0.18 if side == "l" else 0.18, 0.5, -1.0))
		var foot_basis: Basis = rest[bone_ids["foot_" + side]].basis
		if spinning: foot_basis = Basis(Vector3.UP, turn) * foot_basis
		foot_basis = source_to_game * Basis(Vector3.RIGHT, foot_pitch) * source_to_game.inverse() * foot_basis
		solve_limb("thigh_" + side, "calf_" + side, "foot_" + side, rig.to_local(controls.to_global(target)), rig.to_local(pole), foot_basis)
	# Closed fingers belong to the base rig, not a procedural hand overlay.
	for side in ["l", "r"]:
		var gripping: bool = side == "r" or fighter.guarding or fighter.attack_left > 0 or fighter.healing_left > 0
		for finger in ["index", "middle", "ring", "pinky", "thumb"]:
			for segment in range(1, 4):
				var id: int = bone_ids.get("%s_0%d_%s" % [finger, segment, side], -1)
				if id < 0: continue
				var base := rig.get_bone_rest(id).basis.get_rotation_quaternion()
				rig.set_bone_pose_rotation(id, base * Quaternion(Vector3.RIGHT, (-0.38 if finger == "thumb" else -0.8) if gripping else -0.18))
	# Smooth small joint changes and clip transitions without changing hit timing.
	# Finisher/reset poses must apply immediately, including their floor alignment.
	var snap_pose := fighter.combat_locked or blended_pose.size() != rig.get_bone_count()
	var weight := 1.0 if snap_pose else 1.0 - exp(-32.0 * delta)
	if blended_pose.size() != rig.get_bone_count(): blended_pose.resize(rig.get_bone_count())
	for index in range(rig.get_bone_count()):
		var desired := rig.get_bone_pose(index)
		var blended := desired if snap_pose else blended_pose[index].interpolate_with(desired, weight)
		blended_pose[index] = blended
		rig.set_bone_pose_position(index, blended.origin)
		rig.set_bone_pose_rotation(index, blended.basis.get_rotation_quaternion())
	for name_ in ["pelvis", "spine_01", "hand_r", "hand_l", "foot_l", "foot_r"]:
		last_pose[name_] = rig.get_bone_global_pose(bone_ids[name_])

func set_global(index: int, pose: Transform3D) -> void:
	var parent := rig.get_bone_parent(index)
	var local := pose if parent < 0 else rig.get_bone_global_pose(parent).affine_inverse() * pose
	rig.set_bone_pose_position(index, local.origin)
	rig.set_bone_pose_rotation(index, local.basis.orthonormalized().get_rotation_quaternion())

func solve_limb(upper_name: String, lower_name: String, end_name: String, target: Vector3, pole: Vector3, end_basis: Basis) -> void:
	var upper: int = bone_ids[upper_name]
	var lower: int = bone_ids[lower_name]
	var end: int = bone_ids[end_name]
	# Raise the shoulder girdle with an overhead arm instead of stretching
	# the humerus from a fixed socket. This also keeps the collar/sleeve aligned.
	if upper_name.begins_with("upperarm"):
		var side := "l" if upper_name.ends_with("l") else "r"
		var clavicle_id: int = bone_ids["clavicle_"+side]
		var clavicle := rig.get_bone_global_pose(clavicle_id)
		var socket_height := rig.get_bone_global_pose(upper).origin.y
		var lift := clampf((target.y-socket_height)*0.25,0,0.18)
		clavicle.basis = Basis(Vector3.BACK,lift*(1.0 if side=="l" else -1.0))*clavicle.basis
		set_global(clavicle_id,clavicle)
	var shoulder := rig.get_bone_global_pose(upper)
	var length_a := rest[upper].origin.distance_to(rest[lower].origin)
	var length_b := rest[lower].origin.distance_to(rest[end].origin)
	var offset := target - shoulder.origin
	var distance := clampf(offset.length(), absf(length_a - length_b) + 0.001, length_a + length_b - 0.001)
	var direction := offset.normalized()
	if direction.length_squared() < 0.5: return
	var bend := pole - shoulder.origin
	bend = (bend - direction * bend.dot(direction)).normalized()
	if bend.length_squared() < 0.5: bend = direction.cross(Vector3.RIGHT).normalized()
	var along := (length_a * length_a - length_b * length_b + distance * distance) / (2 * distance)
	var height := sqrt(maxf(0, length_a * length_a - along * along))
	var elbow := shoulder.origin + direction * along + bend * height
	var old_direction := (rig.get_bone_global_pose(lower).origin - shoulder.origin).normalized()
	shoulder.basis = Basis(Quaternion(old_direction, (elbow - shoulder.origin).normalized())) * shoulder.basis
	set_global(upper, shoulder)
	var forearm := rig.get_bone_global_pose(lower)
	var end_target := shoulder.origin + direction * distance
	old_direction = (rig.get_bone_global_pose(end).origin - forearm.origin).normalized()
	forearm.basis = Basis(Quaternion(old_direction, (end_target - forearm.origin).normalized())) * forearm.basis
	set_global(lower, forearm)
	var tip := rig.get_bone_global_pose(end)
	tip.basis = end_basis
	set_global(end, tip)



func torso_hip_turn(angle: float, spinning: bool) -> float:
	return 0.0 if spinning else clampf(angle * 0.24, -0.22, 0.22)

func ground_contact(point: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.45, point - Vector3.UP * 0.6, 1, [fighter.get_rid()])
	if is_instance_valid(fighter.opponent): query.exclude = [fighter.get_rid(), fighter.opponent.get_rid()]
	var hit := fighter.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): point.y = hit.position.y + 0.11 * fighter.scale.y
	return point
