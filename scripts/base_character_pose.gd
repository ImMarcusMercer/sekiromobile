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
var limb_bend_axes := {}
var sampled_gait_phase := 0.0
var presentation_time := 0.0
var landing_compression := 0.0
var last_vertical_speed := 0.0
var was_grounded := true
var previous_heading := 0.0
var turn_weight := 0.0
var turn_phase := 0.0
var foot_normals := {}
var travel_blend := Vector3.FORWARD
var counter_pose_left := 0.0
# x = hip lowering, y = idle torso twist, z = stance widening (game units).
const STANCE_PROFILES := {
	"warden": Vector3(0.045,-0.06,0.06), "storm": Vector3(0.025,-0.12,0.02),
	"illusion": Vector3(0.015,0.14,0.015), "colossus": Vector3(0.08,0.03,0.10),
	"mist": Vector3(0.015,-0.18,0.035), "father": Vector3(0.05,0.12,0.04),
	"guardian": Vector3(0.035,-0.10,0.065), "oath": Vector3(0.01,-0.04,0.03),
	"veil": Vector3(0.025,0.18,0.01), "memory": Vector3(0.04,0.15,0.045),
	"demon": Vector3(0.10,-0.02,0.10), "shinobi": Vector3(0.04,-0.15,0.02),
}
var observed_hearts := -1
var phase_settle := 0.0
var combo_hold := {}
var combo_serial := -1
var combo_spine_anchor := Transform3D.IDENTITY
var damage_strength := 0.0
var hit_kind := ""
var counter_recoil_left := 0.0
var fatigue_blend := 0.0
var ready_blend := 0.0
const AUTHORED_MOTION = preload("res://assets/characters/animations/authored_motion.tres")
const MOTION_ALIASES := {"charged": "thrust", "art_gale": "thrust", "art_descent": "heavy", "art_flow": "light_reverse", "art_whirlwind": "sweep", "art_reversal": "deflect", "spin": "sweep", "grab": "heavy", "cross_cut": "light", "rising_cut": "light_reverse", "double_cut": "light", "overhead_cut": "heavy", "advancing": "light", "retreat": "light_reverse"}
const RIGHT_GRIP := Basis(Vector3(0, 0, -1), Vector3.LEFT, Vector3.UP)
const LEFT_GRIP := Basis(Vector3(0, 0, 1), Vector3.RIGHT, Vector3.UP)
const PALM := Vector3(0, 0.06, 0)

func setup(owner_fighter: Fighter, source: Skeleton3D) -> void:
	fighter = owner_fighter
	fighter.item_feedback.connect(func(message: String):
		if message == "JUMP COUNTER": counter_pose_left = 0.4)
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
	previous_velocity = Vector3.ZERO
	lean = Vector3.ZERO
	limb_bend_axes.clear()
	last_pose.clear()
	if is_instance_valid(fighter) and is_instance_valid(fighter.base_character):
		var secondary: SecondaryMotion = fighter.base_character.get_meta("secondary_motion", null)
		if secondary != null: secondary.reset_motion()
	sampled_gait_phase = 0.0
	landing_compression = 0.0
	last_vertical_speed = 0.0
	was_grounded = true
	turn_weight = 0.0
	turn_phase = 0.0
	foot_normals.clear()
	travel_blend = Vector3.FORWARD
	counter_pose_left = 0.0
	phase_settle = 0.0
	combo_hold.clear()
	combo_serial = -1
	damage_strength = 0.0
	hit_kind = ""
	counter_recoil_left = 0.0
	fatigue_blend = 0.0
	ready_blend = 0.0
	observed_hearts = fighter.hearts if is_instance_valid(fighter) else -1
	previous_heading = controls.global_rotation.y if is_instance_valid(controls) else 0.0
	last_location = fighter.global_position if is_instance_valid(fighter) else Vector3.ZERO

func _process_modification() -> void:
	apply_pose()

func apply_pose() -> void:
	if not is_instance_valid(fighter) or rig == null or rest.is_empty(): return
	rig.reset_bone_poses()
	var body := controls.get_node("UpperBody") as Node3D
	var clip := str(fighter.anim_player.assigned_animation).trim_prefix("named_")
	var walking := clip in ["walk", "guard_walk"]
	var dashing := clip == "dash"
	var delta := minf(get_process_delta_time(), 0.05)
	presentation_time += delta
	if observed_hearts > 1 and fighter.hearts == 1: phase_settle = 1.0
	observed_hearts = fighter.hearts
	phase_settle = maxf(0.0, phase_settle - delta)
	counter_recoil_left = maxf(0.0, counter_recoil_left - delta)
	damage_strength = move_toward(damage_strength, 0.0, delta * 1.5)
	counter_pose_left = maxf(0.0, counter_pose_left - delta)
	var grounded := fighter.presentation_grounded()
	if grounded and not was_grounded:
		landing_compression = clampf(-last_vertical_speed / 22.0, 0.08, 0.28)
	was_grounded = grounded
	last_vertical_speed = fighter.velocity.y
	landing_compression = move_toward(landing_compression, 0.0, delta * 1.0)
	var heading := controls.global_rotation.y
	var heading_delta := wrapf(heading - previous_heading, -PI, PI)
	previous_heading = heading
	var can_turn := clip in ["idle", "block"] and grounded and not fighter.combat_locked
	turn_weight = lerpf(turn_weight, clampf(absf(heading_delta) / maxf(delta, 0.001), 0.0, 1.0) if can_turn else 0.0, 1.0 - exp(-12.0 * delta))
	turn_phase += delta * 11.0 * turn_weight
	var guarding := fighter.guarding or clip in ["block", "guard_walk", "deflect", "parry", "block_hit"]
	guard_blend = lerpf(guard_blend, 1.0 if guarding else 0.0, 1.0 - exp(-24.0 * delta))
	var phase := fighter.anim_player.current_animation_position / maxf(0.001, fighter.anim_player.current_animation_length) * TAU if walking else 0.0
	var speed := Vector2(fighter.velocity.x, fighter.velocity.z).length()
	var gait_axis := controls.global_basis.inverse() * Vector3(fighter.velocity.x, 0, fighter.velocity.z)
	if gait_axis.length_squared() > 0.01: gait_axis = gait_axis.normalized()
	var directional_stride := (1.0 - maxf(0, gait_axis.z) * 0.22) * (1.0 - absf(gait_axis.x) * 0.14)
	var ready := is_instance_valid(fighter.opponent) and fighter.opponent.hearts > 0 and not fighter.combat_locked
	ready_blend = lerpf(ready_blend, 1.0 if ready else 0.0, 1.0 - exp(-8.0 * delta))
	var exhausted := (fighter.posture / maxf(fighter.max_posture, 1.0) > 0.75 or fighter.hp / maxf(fighter.max_hp, 1.0) < 0.3) and ready
	fatigue_blend = lerpf(fatigue_blend, 1.0 if exhausted else 0.0, 1.0 - exp(-5.0 * delta))
	var moving := walking and speed > 0.15 and fighter.presentation_grounded() and (fighter.is_physics_processing() or fighter.network_replica)
	motion_blend = lerpf(motion_blend, clampf(speed / Fighter.MOVE_SPEED, 0, 1) if walking else 0.0, 1.0 - exp(-12.0 * delta))
	if moving:
		# A complete gait cycle covers two strides. Distance, not clip time,
		# controls cadence so slow circling does not play a full-speed run.
		gait_phase += speed * delta / ((1.50 if guarding else 1.90) * directional_stride) * TAU
		phase = gait_phase
	if fighter.global_position.distance_to(last_location) > 2.0:
		reset_blend()
	last_location = fighter.global_position
	if not moving:
		contact_points.clear()
		previous_cycles.clear()
	sampled_gait_phase = phase
	var stride := (0.29 if guarding else 0.46) * motion_blend * directional_stride
	var local_velocity := controls.global_basis.inverse() * Vector3(fighter.velocity.x, 0, fighter.velocity.z)
	var acceleration := (local_velocity - previous_velocity) / maxf(delta, 0.001)
	previous_velocity = local_velocity
	var desired_lean := Vector3(clampf(-local_velocity.z * 0.025 - acceleration.z * 0.0015, -0.13, 0.17), 0, clampf(-local_velocity.x * 0.025, -0.12, 0.12)) if walking or dashing else Vector3.ZERO
	lean = lean.lerp(desired_lean, 1.0 - exp(-10.0 * delta))
	var travel := controls.global_basis.inverse() * Vector3(fighter.velocity.x, 0, fighter.velocity.z)
	if travel.length_squared() < 0.01: travel = Vector3.FORWARD
	travel = travel.normalized()
	travel_blend = travel_blend.lerp(travel, 1.0 - exp(-16.0 * delta))
	if travel_blend.length_squared() > 0.01: travel = travel_blend.normalized()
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
	var stance: Vector3 = STANCE_PROFILES.get(fighter.ai_style, Vector3.ZERO) if not fighter.is_player else Vector3.ZERO
	var hip_offset := Vector3(0, -0.045 - guard_blend * 0.10, 0)
	if clip in ["idle", "block", "walk", "guard_walk"]: hip_offset.y -= stance.x
	if clip == "idle": hip_offset.y -= ready_blend * 0.025 + fatigue_blend * 0.035
	if clip in ["block_hit", "parry", "deflect"]:
		var absorb_phase := fighter.anim_player.current_animation_position / maxf(fighter.anim_player.current_animation_length, 0.001)
		hip_offset.y -= sin(absorb_phase * PI) * (0.055 if clip == "block_hit" else 0.025)
	if clip == "hit":
		hip_offset.y -= damage_strength * 0.04
		if hit_kind == "sweep": hip_offset.y -= sin(clampf(fighter.reaction_left / CombatRules.SWEEP_HIT_LOCK, 0, 1) * PI) * 0.06
	if not fighter.combat_locked:
		hip_offset.y -= landing_compression
		if clip in ["idle", "block", "stagger"]:
			hip_offset.y += sin(presentation_time * 2.2) * (0.006 if clip == "stagger" else 0.009)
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
	if clip == "hit":
		torso_rotation.x -= damage_strength * 0.10
		torso_rotation.x += sin(counter_recoil_left / 0.75 * PI) * 0.12
	if fighter.knockback_left > 0 and clip == "hit":
		var local_push := controls.global_basis.inverse() * fighter.knockback_direction
		torso_rotation += Vector3(local_push.z, 0, -local_push.x) * clampf(fighter.knockback_left / CombatRules.THRUST_KNOCKBACK_DURATION, 0, 1) * 0.10
	if clip in ["hit", "block_hit"] and is_instance_valid(fighter.opponent):
		var hit_direction := controls.global_basis.inverse() * (fighter.opponent.global_position - fighter.global_position).normalized()
		var reaction_progress := fighter.anim_player.current_animation_position / maxf(fighter.anim_player.current_animation_length, 0.001)
		torso_rotation += Vector3(hit_direction.z * 0.07, 0, -hit_direction.x * 0.08) * sin(reaction_progress * PI)
	if not fighter.combat_locked:
		torso_rotation.x += landing_compression * 0.6
	if dashing:
		var local_dash := controls.global_basis.inverse() * fighter.dash_direction
		torso_rotation = Vector3(-local_dash.z * 0.26, local_dash.x * 0.08, -local_dash.x * 0.20)
	if clip in ["idle", "block"]:
		torso_rotation += Vector3(stance.x, stance.y, 0.0)
		torso_rotation.y += sin(phase_settle * PI) * 0.08
		torso_rotation.x += sin(presentation_time * 2.2) * 0.008
		if clip == "idle": torso_rotation.x += ready_blend * 0.02 + fatigue_blend * 0.10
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
		head.basis = source_to_game * Basis.from_euler(Vector3(portrait_head_pitch + sin(presentation_time * 1.7) * 0.006, portrait_head_turn + sin(presentation_time * 0.8) * 0.009, 0)) * source_to_game.inverse() * head.basis
		set_global(bone_ids.Head, head)
	if is_zero_approx(portrait_head_turn): apply_authored_motion(clip, source_to_game)
	var grip_local := controls.to_local(fighter.sword_pivot.global_position)
	grip_local.x *= 0.65
	var grip := controls.to_global(grip_local)
	var oath_equipment := fighter.get_node_or_null("OathEquipment")
	if oath_equipment != null and oath_equipment.mode == "sheathed": grip = oath_equipment.sheath_grip()
	var weapon_basis := rig.global_basis.orthonormalized().inverse() * fighter.sword_pivot.global_basis.orthonormalized()
	if oath_equipment != null and clip.begins_with("oath/"):
		var weapon_control := controls.get_node("OathWeaponControl") as Node3D
		grip = weapon_control.global_position if oath_equipment.mode != "sheathed" else oath_equipment.sheath_grip()
		weapon_basis = rig.global_basis.orthonormalized().inverse() * weapon_control.global_basis.orthonormalized()
		if oath_equipment.mode == "sheathed":
			weapon_basis = rig.global_basis.orthonormalized().inverse() * oath_equipment.sheath_basis() * Basis(Vector3.RIGHT,PI)
	# A two-handed guard in front of the chest, with the blade above the face.
	# Normal player carriage: one hand beside the hip, point forward and down.
	# Keep guard, charged windups and authoritative attack poses independent.
	if fighter.is_player and clip in ["idle", "walk"] and not fighter.guarding and not fighter.light_pending and fighter.attack_left <= 0:
		grip = controls.to_global(Vector3(.43, 1.22, .02))
		weapon_basis = rig.global_basis.orthonormalized().inverse() * controls.global_basis.orthonormalized() * Basis.from_euler(Vector3(-1.9, 0, -.12))
	grip = grip.lerp(controls.to_global(Vector3(0.28, 1.98, -0.40)), guard_blend)
	var guard_reaction := 0.0
	if clip in ["deflect", "parry", "block_hit", "art_reversal"]:
		var reaction_phase := clampf(fighter.anim_player.current_animation_position / maxf(0.001, fighter.anim_player.current_animation_length),0,1)
		guard_reaction = sin(reaction_phase * PI) * (-0.16 if clip == "block_hit" else 0.22)
		grip += controls.global_basis * Vector3(guard_reaction * 0.12,guard_reaction * 0.18,guard_reaction * 0.20)
	var guard_basis := source_to_game * Basis.from_euler(Vector3(-0.08 + guard_reaction, guard_reaction * 0.3, 1.32 - guard_reaction))
	weapon_basis = weapon_basis.slerp(guard_basis, guard_blend)
	if clip == "deathblow" and is_instance_valid(fighter.opponent):
		var victim := fighter.opponent
		var contact := victim.visual.get_node("UpperBody") as Node3D
		var destination := contact.to_global(Vector3(0, 0.16, -0.12))
		var aim := rig.global_basis.inverse() * (destination - grip).normalized()
		var execution_progress := fighter.anim_player.current_animation_position / maxf(fighter.anim_player.current_animation_length, 0.001)
		var contact_weight := smoothstep(0.18, 0.32, execution_progress) * (1.0 - smoothstep(0.48, 0.70, execution_progress))
		var blade_axis := weapon_basis * fighter.katana_model.basis.x.normalized()
		var aligned := Basis(Quaternion(blade_axis.normalized(), aim.normalized())) * weapon_basis
		weapon_basis = weapon_basis.slerp(aligned, contact_weight)
	var advanced_weapon := fighter.weapon_controller
	if advanced_weapon != null and advanced_weapon.pose_active():
		grip = advanced_weapon.right_grip()
		weapon_basis = rig.global_basis.orthonormalized().inverse() * advanced_weapon.control.global_basis.orthonormalized()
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
		if is_instance_valid(fighter.opponent):
			var contact_body := fighter.opponent.visual.get_node("UpperBody") as Node3D
			var support := rig.to_local(contact_body.to_global(Vector3(0.18, 0.35, -0.05)))
			var progress := fighter.anim_player.current_animation_position / maxf(fighter.anim_player.current_animation_length, 0.001)
			left_target = left_target.lerp(support, smoothstep(0.05, 0.20, progress) * (1.0 - smoothstep(0.50, 0.75, progress)))
	elif advanced_weapon != null and advanced_weapon.pose_active():
		left_target = rig.to_local(advanced_weapon.left_grip())-left_basis*PALM
	elif guard_blend > 0.1 or fighter.light_pending or fighter.attack_left > 0:
		left_target = rig.to_local(grip) + weapon_basis * Vector3(0, -0.17, 0) - left_basis * PALM
		if oath_equipment != null and oath_equipment.mode == "polearm":
			left_target = rig.to_local(grip) + weapon_basis * Vector3(0, .44, 0) - left_basis * PALM
		elif oath_equipment != null and oath_equipment.mode == "sheathed":
			left_basis = rig.global_basis.orthonormalized().inverse() * oath_equipment.sheath_basis() * LEFT_GRIP
			left_target = rig.to_local(oath_equipment.sheath_mouth())-left_basis*PALM
	elif oath_equipment != null and oath_equipment.mode == "equip_reach":
		left_basis = rig.global_basis.orthonormalized().inverse() * oath_equipment.sheath_basis() * LEFT_GRIP
		left_target = rig.to_local(oath_equipment.sheath_mouth())-left_basis*PALM
	else:
		var free_hand := Vector3(-0.34, 0.16, 0.04)
		var shoulder_anchor := Vector3(-0.30, 0.48, 0.0)
		var left_arm := controls.get_node("UpperBody/LeftArm") as Node3D
		free_hand = shoulder_anchor + Basis.from_euler(left_arm.rotation * 0.5) * (free_hand - shoulder_anchor)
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
		var kneel_amount := clampf(-thigh.rotation.x / 1.15, 0, 1) if clip in ["stagger", "stagger_recover", "deathblow_victim"] else 0.0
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
				target.y += sin(progress * PI) * (0.14 if guarding else 0.22) * motion_blend
				foot_pitch = sin(progress * TAU) * 0.28
			else:
				foot_pitch = lerpf(-0.10, 0.20, progress)
			if moving:
				var desired_contact := controls.to_global(target)
				var previous: float = previous_cycles.get(side, 1.0)
				if cycle < 0.6:
					if previous >= 0.6 or not contact_points.has(side):
						contact_points[side] = ground_contact(desired_contact, side)
					var planted: Vector3 = contact_points[side]
					# Release a planted foot if a collision/root turn would overextend it.
					if planted.distance_to(desired_contact) < 0.65:
						target = controls.to_local(planted)
					else: contact_points[side] = ground_contact(desired_contact, side)
				previous_cycles[side] = cycle
		elif clip == "jump" or (not fighter.presentation_grounded() and (fighter.is_physics_processing() or fighter.network_replica) and not fighter.combat_locked):
			var tuck := clampf(0.35 + fighter.velocity.y / Fighter.JUMP_SPEED * 0.65, 0, 1)
			target.y += (0.24 if side == "l" else 0.12) * tuck
			target.z += (0.22 if side == "l" else -0.14) * tuck
			foot_pitch = -0.3 * tuck + clampf(-fighter.velocity.y / 20.0, 0.0, 0.25)
			if counter_pose_left > 0:
				var kick := sin(counter_pose_left / 0.4 * PI)
				target.z += (-0.30 if side == "r" else 0.18) * kick
				target.y += (0.05 if side == "r" else 0.20) * kick
		elif dashing:
			var dash_travel := controls.global_basis.inverse() * fighter.dash_direction
			if dash_travel.length_squared() < 0.1: dash_travel = Vector3.FORWARD
			var dash_phase := clampf(fighter.anim_player.current_animation_position / CombatRules.DASH_DURATION, 0, 1)
			target += dash_travel * sin(dash_phase * PI) * (0.42 if side == "l" else -0.38)
			if side == "r": target.y += sin(dash_phase * PI) * 0.12
		else:
			target.z += sin(thigh.rotation.x) * 0.35
			target.y += maxf(0, -sin(thigh.rotation.x)) * 0.09
		if clip == "idle": target.z += (-0.07 if side == "l" else 0.06) * ready_blend
		if clip in ["idle", "block", "walk", "guard_walk"]:
			target.x += (-stance.z if side == "l" else stance.z)
		if clip == "mikiri":
			var counter_progress := clampf(fighter.anim_player.current_animation_position / maxf(fighter.anim_player.current_animation_length, 0.001), 0, 1)
			var plant := smoothstep(0.0, 0.22, counter_progress) * (1.0 - smoothstep(0.65, 1.0, counter_progress))
			if side == "r":
				target.z -= 0.42 * plant
				target.y += sin(counter_progress * PI) * 0.14
				foot_pitch -= 0.18 * plant
			else: target.z += 0.12 * plant
		if fighter.knockback_left > 0 and clip == "hit":
			var recoil_phase := 1.0 - clampf(fighter.knockback_left / CombatRules.THRUST_KNOCKBACK_DURATION, 0, 1)
			var push := controls.global_basis.inverse() * fighter.knockback_direction
			target += push * sin(recoil_phase * PI) * (0.20 if side == "r" else -0.08)
			if side == "r": target.y += sin(recoil_phase * PI) * 0.07
		if turn_weight > 0.01:
			var turn_step := sin(turn_phase + (PI if side == "r" else 0.0))
			target.y += maxf(0.0, turn_step) * turn_weight * 0.09
			target.z += turn_step * turn_weight * 0.07
		target.x += (-0.08 if side == "l" else 0.08) * guard_blend * (1 - kneel_amount)
		target.z += (-0.25 if side == "l" else 0.18) * guard_blend * (1 - kneel_amount)
		if spinning: target = Basis(Vector3.UP, turn) * target
		var pole := controls.to_global(Vector3(-0.18 if side == "l" else 0.18, 0.5, -1.0))
		var foot_basis: Basis = rest[bone_ids["foot_" + side]].basis
		if moving and foot_normals.has(side):
			var normal: Vector3 = controls.global_basis.inverse() * foot_normals[side]
			var tilt := Quaternion(Vector3.UP, normal.normalized())
			foot_basis = source_to_game * Basis(Quaternion.IDENTITY.slerp(tilt, 0.7)) * source_to_game.inverse() * foot_basis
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
				if oath_equipment != null and gripping:
					# Bone pose rotations are relative to rest; multiplying by the
					# rest basis again opens/twists the supplied finger chains.
					var curl: float = -.45 if finger == "thumb" else [-.85,-1.10,-.80][segment-1]
					rig.set_bone_pose_rotation(id,Quaternion(Vector3.RIGHT,curl))
	# Smooth small joint changes and clip transitions without changing hit timing.
	# Finisher/reset poses must apply immediately, including their floor alignment.
	var snap_pose := fighter.combat_locked or blended_pose.size() != rig.get_bone_count()
	if oath_equipment != null and clip.begins_with("oath/") and oath_equipment.mode != "sheathed" and absf(fighter.attack_impact_left) <= .08:
		# These clips already blend their control tracks. A second temporal
		# filter would put the visible blade behind its registered contact.
		snap_pose = true
	# Hold the completed strike's upper body while a legal follow-up is queued.
	# The next attack releases the latch by serial; hit timing stays in Fighter.
	var hold_combo := fighter.queued_attack != "" and fighter.queue_left > 0 and fighter.attack_done and fighter.reaction_left <= 0 and not fighter.combat_locked
	if not hold_combo or combo_serial != fighter.attack_serial:
		combo_hold.clear()
		combo_serial = fighter.attack_serial
	if hold_combo and combo_hold.is_empty():
		combo_spine_anchor = rig.get_bone_global_pose(bone_ids.spine_01)
		for bone in ["spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]:
			if bone_ids.has(bone): combo_hold[bone_ids[bone]] = rig.get_bone_pose(bone_ids[bone])
	var response := pose_response(clip)
	var weight := 1.0 if snap_pose else 1.0 - exp(-response * delta)
	if blended_pose.size() != rig.get_bone_count(): blended_pose.resize(rig.get_bone_count())
	for index in range(rig.get_bone_count()):
		var desired: Transform3D = combo_hold.get(index, rig.get_bone_pose(index))
		if hold_combo and index == bone_ids.spine_01:
			desired = rig.get_bone_global_pose(rig.get_bone_parent(index)).affine_inverse() * combo_spine_anchor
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
	bend = bend - direction * bend.dot(direction)
	# Near a collinear pole, preserve the previous bend plane instead of
	# choosing a zero cross product or flipping the elbow/knee arbitrarily.
	if bend.length_squared() < 0.0001:
		var previous_bend: Vector3 = limb_bend_axes.get(upper_name, Vector3.ZERO)
		bend = previous_bend - direction * previous_bend.dot(direction)
	if bend.length_squared() < 0.0001:
		var reference := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		bend = direction.cross(reference)
	bend = bend.normalized()
	limb_bend_axes[upper_name] = bend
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

func ground_contact(point: Vector3, side := "") -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.45, point - Vector3.UP * 0.6, 1, [fighter.get_rid()])
	if is_instance_valid(fighter.opponent): query.exclude = [fighter.get_rid(), fighter.opponent.get_rid()]
	var hit := fighter.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		point.y = hit.position.y + 0.11 * fighter.scale.y
		if side != "": foot_normals[side] = Vector3.UP.lerp(hit.normal, 0.7).normalized()
	return point

func apply_authored_motion(clip: String, source_to_game: Basis) -> void:
	var peril_clip := clip.begins_with("peril_")
	clip = clip.trim_prefix("peril_")
	var name_: String = clip if AUTHORED_MOTION.has_animation(clip) else str(MOTION_ALIASES.get(clip, clip))
	if not AUTHORED_MOTION.has_animation(name_): return
	var motion: Animation = AUTHORED_MOTION.get_animation(name_)
	var progress := clampf(fighter.anim_player.current_animation_position / maxf(0.001, fighter.anim_player.current_animation_length), 0, 1)
	if clip in ["light", "light_reverse", "heavy", "thrust", "sweep", "spin", "grab", "cross_cut", "rising_cut", "overhead_cut", "double_cut", "advancing", "retreat", "art_gale", "art_descent", "art_whirlwind", "art_flow"]:
		var profile := CombatRules.attack_profile(clip)
		var rate := 0.55 if peril_clip and clip == "thrust" else 1.0
		var impact: float = float(profile.startup) / rate + (CombatRules.peril_windup(clip) if peril_clip else 0.0)
		var length := maxf(fighter.anim_player.current_animation_length, 0.001)
		var duration: float = (float(profile.startup) + float(profile.recovery)) / rate + (CombatRules.peril_windup(clip) if peril_clip else 0.0)
		if clip != "art_flow": impact *= length / maxf(duration, 0.001)
		var playing := fighter.anim_player.get_animation(fighter.anim_player.assigned_animation)
		if playing.has_meta("impact_time"): impact = float(playing.get_meta("impact_time"))
		var time := fighter.anim_player.current_animation_position
		progress = 0.5 * clampf(time / maxf(impact, 0.001), 0, 1) if time <= impact else 0.5 + 0.5 * clampf((time - impact) / maxf(length - impact, 0.001), 0, 1)
	if clip in ["walk", "guard_walk"]:
		progress = fposmod(sampled_gait_phase / TAU, 1.0)
	for track in range(motion.get_track_count()):
		var bone := str(motion.track_get_path(track).get_subname(0))
		if not bone_ids.has(bone): continue
		var pose := rig.get_bone_global_pose(bone_ids[bone])
		var rotation := motion.rotation_track_interpolate(track, progress)
		if clip in ["walk", "guard_walk"]:
			rotation = Quaternion.IDENTITY.slerp(rotation, motion_blend)
		pose.basis = source_to_game * Basis(rotation) * source_to_game.inverse() * pose.basis
		set_global(bone_ids[bone], pose)

func notify_hit(kind: String, amount: float) -> void:
	hit_kind = kind
	damage_strength = clampf(amount / 90.0, 0.15, 1.0)

func pose_response(clip: String) -> float:
	match clip:
		"idle": return 18.0
		"walk", "guard_walk": return 24.0
		"block": return 30.0
		"dash", "mikiri", "deflect", "parry": return 44.0
		"jump": return 26.0
		"hit", "block_hit": return 38.0
		"stagger_recover", "heal": return 20.0
	return 36.0
