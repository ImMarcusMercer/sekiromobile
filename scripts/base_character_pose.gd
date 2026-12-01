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
var guard_side := 1.0 # Character's right (+1) or left (-1), not camera side.
var guard_side_target := 1.0
var guard_side_override := 0.0 # Isolated visual review; zero selects automatically.
var guard_attack_seen := -1
var guard_attacker_seen := 0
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
var boss_foot_contacts := {}
var boss_foot_serial := -1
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
	boss_foot_contacts.clear()
	boss_foot_serial = -1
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
	var choreography := CombatChoreography.sample(fighter,clip)
	var walking := clip in ["walk", "guard_walk"] or (fighter.art_preparing and Vector2(fighter.velocity.x,fighter.velocity.z).length()>.15)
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
	if fighter.is_player: update_guard_side(delta)
	if not choreography.is_empty() and choreography.name in ["block","block_hit","parry"]:
		# Both guard sides need matching body rotation, including release and
		# the cross-front transition. A fixed right-guard torso pinches the
		# support arm when the weapon changes to the left side.
		choreography.chest.y *= guard_side
		choreography.hips.y *= guard_side
		if choreography.name == "block":
			for channel in ["hip","hips","chest","left","right"]: choreography[channel] *= guard_blend
	var phase := fighter.anim_player.current_animation_position / maxf(0.001, fighter.anim_player.current_animation_length) * TAU if walking else 0.0
	var speed := Vector2(fighter.velocity.x, fighter.velocity.z).length()
	var gait_axis := controls.global_basis.inverse() * Vector3(fighter.velocity.x, 0, fighter.velocity.z)
	if gait_axis.length_squared() > 0.01: gait_axis = gait_axis.normalized()
	var directional_stride := (1.0 - maxf(0, gait_axis.z) * 0.22) * (1.0 - absf(gait_axis.x) * 0.14)
	var ready := is_instance_valid(fighter.opponent) and fighter.opponent.hearts > 0 and not fighter.combat_locked
	ready_blend = lerpf(ready_blend, 1.0 if ready else 0.0, 1.0 - exp(-8.0 * delta))
	var exhausted := (fighter.posture / maxf(fighter.max_posture, 1.0) > 0.75 or fighter.hp / maxf(fighter.max_hp, 1.0) < 0.3) and ready
	fatigue_blend = lerpf(fatigue_blend, 1.0 if exhausted else 0.0, 1.0 - exp(-5.0 * delta))
	# Distance-driven foot planting also applies to manually clocked Fighter
	# reviews; root displacement below remains the source of gait cadence.
	var moving := walking and speed > 0.15 and fighter.presentation_grounded()
	motion_blend = lerpf(motion_blend, clampf(speed / Fighter.MOVE_SPEED, 0, 1) if walking else 0.0, 1.0 - exp(-12.0 * delta))
	var player_gait := fighter.is_player and walking
	var run_weight := smoothstep(.35,1.0,clampf(speed/Fighter.MOVE_SPEED,0,1))
	var duty := lerpf(.64,.50,run_weight) if player_gait and not guarding else .60
	var stride := (0.29 if guarding else 0.46) * motion_blend * directional_stride
	if player_gait:
		stride = (lerpf(.18,.31,run_weight) if guarding else lerpf(.23,.48,run_weight))*directional_stride
		stride *= smoothstep(0,.3,speed)
	if moving:
		# A complete gait cycle covers two strides. Distance, not clip time,
		# controls cadence so slow circling does not play a full-speed run.
		var cycle_distance := maxf(.35,2.0*stride/duty) if player_gait else (1.50 if guarding else 1.90)*directional_stride
		var displacement := fighter.global_position-last_location
		var traveled := Vector2(displacement.x,displacement.z).length()
		gait_phase += (traveled if player_gait and traveled < 2.0 else speed*delta) / cycle_distance * TAU
		phase = gait_phase
	if fighter.global_position.distance_to(last_location) > 2.0:
		reset_blend()
	last_location = fighter.global_position
	if not moving:
		contact_points.clear()
		previous_cycles.clear()
	sampled_gait_phase = phase
	var local_velocity := controls.global_basis.inverse() * Vector3(fighter.velocity.x, 0, fighter.velocity.z)
	var acceleration := (local_velocity - previous_velocity) / maxf(delta, 0.001)
	previous_velocity = local_velocity
	var desired_lean := Vector3(clampf(-local_velocity.z * 0.025 - acceleration.z * 0.0015, -0.13, 0.17), 0, clampf(-local_velocity.x * 0.025, -0.12, 0.12)) if walking or dashing else Vector3.ZERO
	if player_gait: desired_lean.x = clampf(local_velocity.z*.025+acceleration.z*.001,-.15,.10)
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
	if not choreography.is_empty() and choreography.name != "thrust": body_shift = Vector3.ZERO
	if player_gait:
		# One distance-driven phase controls body bob and footfalls. The loop
		# animation remains a control clip, not a second competing gait clock.
		body_shift = controls.global_basis*Vector3(0,-(1.0-cos(phase*2))*.010,0)
	pelvis.origin += rig.global_basis.inverse() * body_shift
	var stance: Vector3 = STANCE_PROFILES.get(fighter.ai_style, Vector3.ZERO) if not fighter.is_player else Vector3.ZERO
	var hip_offset := Vector3(0, -0.045 - guard_blend * 0.10, 0)
	var recovery_pose := clip in ["arsenal/boss_posture_channel","arsenal/boss_posture_brace"]
	var recovery_at := fighter.anim_player.current_animation_position if recovery_pose else 0.0
	var recovery_weight := smoothstep(0,.25,recovery_at)*(1.0-smoothstep(CombatRules.BOSS_RECOVERY_DURATION-.25,CombatRules.BOSS_RECOVERY_DURATION,recovery_at)) if recovery_pose else 0.0
	if recovery_pose: hip_offset.y -= .12*recovery_weight
	if player_gait: hip_offset.y -= .07*run_weight
	if fighter.art_preparing: hip_offset.y -= .24
	if not fighter.is_player and fighter.attack_left > 0 and CombatRules.warning_type(fighter.attack_kind) == "SWEEP": hip_offset.y -= .12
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
		hip_offset += Vector3(sin(phase) * (.018 if player_gait else .035), -absf(sin(phase)) * (.012 if player_gait else .025), 0)
	pelvis.origin += rig.global_basis.inverse() * controls.global_basis * hip_offset
	var hip_twist := sin(phase) * 0.075 if walking else torso_hip_turn(body.rotation.y, spinning)
	if not choreography.is_empty():
		# Exported pelvis/feet share the same authored timeline. No root travel
		# is added to Fighter; the authority retains every movement/collision.
		if choreography.name not in ["block","block_hit","parry","thrust"]:
			pelvis.origin += rig.global_basis.inverse()*controls.global_basis*(choreography.hip-hip_offset)
			hip_twist = 0.0
			pelvis.basis = source_to_game*Basis.from_euler(choreography.hips)*source_to_game.inverse()*pelvis.basis
	if player_gait: hip_twist = -sin(phase)*.028
	pelvis.basis = source_to_game * Basis(Vector3.UP, hip_twist) * source_to_game.inverse() * pelvis.basis
	set_global(bone_ids.pelvis, pelvis)
	var spine := rig.get_bone_global_pose(bone_ids.spine_01)
	var torso_rotation := body.rotation
	var player_thrust := fighter.is_player and (fighter.light_pending or (fighter.attack_left>0 and fighter.attack_kind in ["thrust","art_gale"]))
	var thrust_at := fighter.anim_player.current_animation_position if fighter.anim_player.current_animation != "" else 0.0
	var thrust_drive := 0.0 if fighter.light_pending else smoothstep(.05,.32,thrust_at)
	var thrust_recover := 0.0 if fighter.light_pending else smoothstep(.37,.60,thrust_at)
	if player_gait: torso_rotation = Vector3(-.025,sin(phase)*.045,sin(phase)*.010)
	if fighter.art_preparing: torso_rotation = body.rotation+Vector3(0,sin(phase)*.02,0)
	if fighter.art_preparing: torso_rotation.x -= .18
	if spinning: torso_rotation.y = 0
	torso_rotation = torso_rotation.lerp(Vector3(0.06, -0.25, 0.025), guard_blend)
	if fighter.is_player: torso_rotation.y = lerpf(torso_rotation.y,-guard_side*.50,guard_blend)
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
	if player_thrust:
		torso_rotation = Vector3(-.04,lerpf(-.48,.18,thrust_drive),0).lerp(Vector3.ZERO,thrust_recover)
	if not choreography.is_empty() and choreography.name not in ["block","block_hit","parry"] and not player_thrust: torso_rotation = choreography.chest
	elif not choreography.is_empty() and choreography.name in ["block_hit","parry"]: torso_rotation.x += choreography.chest.x*.15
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
	if choreography.is_empty() and is_zero_approx(portrait_head_turn) and not player_thrust: apply_authored_motion(clip, source_to_game)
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
	var guard_grip := Vector3(guard_side*.28,1.94,-.45) if fighter.is_player else Vector3(.28,1.98,-.40)
	grip = grip.lerp(controls.to_global(guard_grip), guard_blend)
	if fighter.is_player: grip += controls.global_basis*Vector3(0,0,-sin(guard_blend*PI)*.25)
	var guard_reaction := 0.0
	if clip in ["deflect", "parry", "block_hit", "art_reversal"]:
		var reaction_phase := clampf(fighter.anim_player.current_animation_position / maxf(0.001, fighter.anim_player.current_animation_length),0,1)
		guard_reaction = sin(reaction_phase * PI) * (-0.16 if clip == "block_hit" else 0.22)
		grip += controls.global_basis * Vector3(guard_reaction * 0.12,guard_reaction * 0.18,guard_reaction * 0.20)
	var guard_roll := -1.05 if fighter.is_player else 1.32
	var guard_basis := source_to_game * Basis.from_euler(Vector3(-0.08 + guard_reaction, guard_reaction * 0.3, guard_roll - guard_reaction))
	if fighter.is_player:
		# The blade runs along the weapon control's +Y. Opposite diagonals:
		# hands on the right -> blade up-left; hands on left -> blade up-right.
		var blade_direction := Vector3(-guard_side*.88,.44,-.10).normalized()
		var across := blade_direction.cross(Vector3.BACK).normalized()
		guard_basis = source_to_game*Basis(across,blade_direction,across.cross(blade_direction).normalized())
	weapon_basis = weapon_basis.slerp(guard_basis, guard_blend)
	if clip == "arsenal/father_backstab":
		var stab_time := fighter.anim_player.current_animation_position
		var raised := Vector3(.22,2.34,-.14)
		var driven := Vector3(.16,1.78,-.32)
		var hand := raised.lerp(driven,smoothstep(.42,.60,stab_time))
		hand = hand.lerp(Vector3(.40,1.94,.08),smoothstep(.90,1.22,stab_time))
		hand = hand.lerp(Vector3(.43,1.22,.02),smoothstep(1.22,1.70,stab_time))
		grip = controls.to_global(hand)
		var blade := Vector3(0,-.95,-.30).normalized()
		var across := blade.cross(Vector3.BACK).normalized()
		weapon_basis = source_to_game*Basis(across,blade,across.cross(blade).normalized())
	if clip in ["deathblow","arsenal/father_backstab"] and is_instance_valid(fighter.opponent):
		var victim := fighter.opponent
		var contact := victim.visual.get_node("UpperBody") as Node3D
		var destination := contact.to_global(Vector3(0, 0.16, -0.12))
		if clip == "arsenal/father_backstab":
			var victim_rig := victim.base_character.skeleton
			destination = victim_rig.to_global(victim_rig.get_bone_global_pose(victim_rig.find_bone("spine_03")).origin)+victim.visual.global_basis.z.normalized()*.14
		var aim := rig.global_basis.inverse() * (destination - grip).normalized()
		var execution_progress := fighter.anim_player.current_animation_position / maxf(fighter.anim_player.current_animation_length, 0.001)
		var contact_weight := smoothstep(0.18, 0.32, execution_progress) * (1.0 - smoothstep(0.48, 0.70, execution_progress))
		var blade_axis := weapon_basis * fighter.katana_model.basis.x.normalized()
		var aligned := Basis(Quaternion(blade_axis.normalized(), aim.normalized())) * weapon_basis
		weapon_basis = weapon_basis.slerp(aligned, contact_weight)
	var advanced_weapon := fighter.weapon_controller
	if player_thrust and (advanced_weapon==null or not advanced_weapon.pose_active()):
		var hand := Vector3(.24,1.77,-.42).lerp(Vector3(.10,1.70,-.84),thrust_drive)
		hand = hand.lerp(Vector3(.10,1.68,-.72),thrust_recover)
		grip = controls.to_global(hand)+body_shift
		var blade := Vector3(.03,.04,-1).normalized()
		var across := blade.cross(Vector3.UP).normalized()
		weapon_basis = source_to_game*Basis(across,blade,across.cross(blade).normalized())
	if fighter.art_preparing and fighter.arsenal != null and is_instance_valid(fighter.arsenal.hip_saya):
		var saya := fighter.arsenal.hip_saya
		grip = controls.to_global(Vector3(-.10,1.50,-.50))
		weapon_basis = rig.global_basis.orthonormalized().inverse()*saya.global_basis.orthonormalized()*Basis(Vector3.RIGHT,PI)
	if fighter.attack_left > 0 and fighter.attack_kind in ["art_one_mind","art_one_mind_finish"]:
		var at := fighter.anim_player.current_animation_position
		var point := Vector3(.10,1.94,-.50)
		var blade := Vector3(-.18,.95,-.20).normalized()
		if fighter.attack_kind == "art_one_mind_finish":
			var sweep := smoothstep(0,.30,at)
			point = Vector3(lerpf(-.18,.18,sweep),1.80,-.46)
			blade = Vector3(cos(lerpf(PI*.85,PI*.15,sweep)),.12,-sin(lerpf(PI*.85,PI*.15,sweep))).normalized()
		else:
			var reference := ReferenceCombatMotion.one_mind(at)
			point = reference.grip
			blade = reference.blade
		grip = controls.to_global(point)
		var across := blade.cross(Vector3.BACK).normalized()
		weapon_basis = source_to_game*Basis(across,blade,across.cross(blade).normalized())
	if fighter.attack_left > 0 and (fighter.attack_kind == "art_mortal_draw" or clip in ["arsenal/dragon_flash","arsenal/dragon_flash_slash"]):
		var at := fighter.anim_player.current_animation_position
		var reference := ReferenceCombatMotion.mortal_draw(at) if fighter.attack_kind == "art_mortal_draw" else ReferenceCombatMotion.dragon_flash(at,1.20)
		grip = controls.to_global(reference.grip)
		var blade: Vector3 = reference.blade
		var across := blade.cross(Vector3.BACK).normalized()
		weapon_basis = source_to_game*Basis(across,blade,across.cross(blade).normalized())

	if advanced_weapon != null and advanced_weapon.pose_active():
		grip = advanced_weapon.right_grip()
		weapon_basis = rig.global_basis.orthonormalized().inverse() * advanced_weapon.control.global_basis.orthonormalized()
	if not fighter.is_player and fighter.ai_style != "oath" and fighter.attack_left > 0 and CombatRules.warning_type(fighter.attack_kind) == "SWEEP" and (advanced_weapon == null or not advanced_weapon.pose_active()):
		var sweeping := 1.0-smoothstep(-.10,.18,fighter.attack_impact_left)
		grip = controls.to_global(Vector3(lerpf(.35,-.28,sweeping),1.08,-.40))
		var blade := Vector3(lerpf(.92,-.92,sweeping),.02,-.45).normalized()
		var across := blade.cross(Vector3.UP).normalized()
		weapon_basis = source_to_game*Basis(across,blade,across.cross(blade).normalized())
	if not choreography.is_empty() and choreography.signature and not fighter.art_preparing and (advanced_weapon == null or not advanced_weapon.pose_active()):
		grip = controls.to_global(choreography.grip)
		var blade: Vector3 = choreography.blade.normalized()
		var across := blade.cross(Vector3.BACK).normalized()
		weapon_basis = source_to_game*Basis(across,blade,across.cross(blade).normalized())
	if recovery_pose and (advanced_weapon == null or not advanced_weapon.pose_active()):
		grip = grip.lerp(controls.to_global(Vector3(0,1.82,-.43) if clip.ends_with("channel") else Vector3(.35,1.65,-.45)),recovery_weight)
		weapon_basis = weapon_basis.slerp(source_to_game,recovery_weight)
	var reference_motion := (not fighter.is_player and fighter.attack_left > 0 and CombatRules.warning_type(fighter.attack_kind) == "SWEEP") or fighter.art_preparing or (fighter.attack_left > 0 and fighter.attack_kind in ["art_one_mind","art_one_mind_finish","art_mortal_draw"]) or clip in ["arsenal/dragon_flash","arsenal/dragon_flash_slash","arsenal/boss_posture_channel","arsenal/boss_posture_brace"]
	if not choreography.is_empty() and str(choreography.name).begins_with("boss_"):
		reference_motion = true # Re-solve grips after smoothing the authored torso.
	if reference_motion and fighter.is_player and fighter.base_character.has_node("SamuraiSecondBase"):
		# The armored native rig has a shorter cross-body reach. Keep the draw
		# on its weapon side so its clavicle need not fold into the breastplate.
		var fitted := controls.to_local(grip)
		fitted.x = maxf(.24,fitted.x)
		if fitted.y < 2.05: fitted.z = minf(-.56,fitted.z)
		grip = controls.to_global(fitted)
	var right_basis := weapon_basis * RIGHT_GRIP
	var right_target := rig.to_local(grip) - right_basis * PALM
	var right_pole := rig.to_local(body.to_global(Vector3(0.75, 0.15, 0.2)).lerp(controls.to_global(Vector3(0.76, 1.75, -0.10)), guard_blend))
	if fighter.is_player:
		var right_guard_pole := Vector3(.70,1.65,-.35).lerp(Vector3(0,1.65,-.70),clampf(-guard_side,0,1))
		right_pole = right_pole.lerp(rig.to_local(controls.to_global(right_guard_pole)),guard_blend)
	if portrait_raised_elbow: right_pole = rig.to_local(controls.to_global(Vector3(0.82,2.20,0.20)))
	if player_thrust:right_pole=rig.to_local(controls.to_global(Vector3(.72,1.62,-.18))+body_shift)
	if reference_motion: right_pole = rig.to_local(controls.to_global(Vector3(2.0,1.68,-.28)))
	if reference_motion:
		solve_reference_arm("r",right_target,right_pole,right_basis)
		grip = rig.to_global(rig.get_bone_global_pose(bone_ids.hand_r).origin+right_basis*PALM)
	else: solve_limb("upperarm_r", "lowerarm_r", "hand_r", right_target, right_pole, right_basis)
	var left_basis := weapon_basis * LEFT_GRIP
	var left_target: Vector3
	if recovery_pose and advanced_weapon != null and advanced_weapon.pose_active():
		# These weapons have their own rendered mount. Retain its two grips
		# while the torso and legs channel, rather than detaching the hands.
		left_target = rig.to_local(advanced_weapon.left_grip())-left_basis*PALM
	elif clip == "arsenal/boss_posture_channel":
		var support_offset := .44 if oath_equipment != null and oath_equipment.mode == "polearm" else -.17
		var support := rig.to_local(grip)+weapon_basis*Vector3(0,support_offset,0)-left_basis*PALM
		left_target = rig.to_local(body.to_global(Vector3(-.34,.16,.04))).lerp(support,recovery_weight)
	elif clip == "arsenal/boss_posture_brace":
		var support := rig.to_local(controls.to_global(Vector3(-.35,1.65,-.45)))-left_basis*PALM
		left_target = rig.to_local(body.to_global(Vector3(-.34,.16,.04))).lerp(support,recovery_weight)
	elif fighter.healing_left > 0 or clip == "heal":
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
	elif fighter.art_preparing and fighter.arsenal != null:
		left_basis = rig.global_basis.orthonormalized().inverse()*fighter.arsenal.hip_saya.global_basis.orthonormalized()*LEFT_GRIP
		left_target = rig.to_local(fighter.arsenal.hip_saya.to_global(Vector3(0,-.07,0)))-left_basis*PALM
	elif fighter.is_player and fighter.attack_left > 0 and fighter.attack_kind in ["art_one_mind","art_one_mind_finish","art_mortal_draw"]:
		# Iaido: the supporting hand guides the saya while the drawing arm cuts.
		# Crossing both wrists onto a rotating hilt pulls the elbow through ribs.
		left_target = rig.to_local(controls.to_global(Vector3(-.48,1.35,-.30)))
		left_basis = source_to_game*Basis(Vector3.FORWARD,Vector3.DOWN,Vector3.LEFT)
		if not choreography.is_empty(): left_target = rig.to_local(controls.to_global(choreography.support))
	elif guard_blend > 0.1 or fighter.light_pending or fighter.attack_left > 0:
		left_target = rig.to_local(grip) + weapon_basis * Vector3(0, -0.17, 0) - left_basis * PALM
		if oath_equipment != null and oath_equipment.mode == "polearm":
			left_target = rig.to_local(grip) + weapon_basis * Vector3(0, .44, 0) - left_basis * PALM
		elif oath_equipment != null and oath_equipment.mode == "gun":
			left_target = rig.to_local(grip) + weapon_basis * Vector3(-.07, -.08, .02) - left_basis * PALM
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
		if walking:
			if player_gait:
				free_hand = shoulder_anchor+Basis.from_euler(Vector3(sin(phase)*.12,0,.02))*(Vector3(-.34,.16,.04)-shoulder_anchor)
			free_hand += Vector3(-travel.x * sin(phase) * 0.09, sin(phase) * (.025 if player_gait else .04), sin(phase) * (lerpf(.10,.21,run_weight) if player_gait else .24))
		if dashing: free_hand += Vector3(-0.16, 0.15, 0.24)
		if fighter.is_player:free_hand+=Vector3(-.08,0,-.16) # Clear the hip sheath and belt armor.
		left_target = rig.to_local(controls.to_global(Vector3(0,1,0)+free_hand)) if player_gait else rig.to_local(body.to_global(free_hand))
		left_basis = source_to_game * Basis(Vector3.FORWARD, Vector3.DOWN, Vector3.LEFT)
	var left_pole := rig.to_local(body.to_global(Vector3(-0.75, 0.15, 0.2)).lerp(controls.to_global(Vector3(-0.42, 1.65, -0.20)), guard_blend))
	if clip == "arsenal/father_backstab": left_pole = rig.to_local(controls.to_global(Vector3(-.40,1.68,-.65)))
	if player_thrust:left_pole=rig.to_local(controls.to_global(Vector3(-.90,1.58,-.85))+body_shift)
	if reference_motion: left_pole = rig.to_local(controls.to_global(Vector3(-2.0,1.68,-.28)))
	if fighter.is_player:
		if guard_blend > .001 and fighter.attack_left <= 0 and not fighter.light_pending and not fighter.art_preparing and fighter.healing_left <= 0 and not fighter.combat_locked and (advanced_weapon == null or not advanced_weapon.pose_active()):
			# Travel from the outside of the left hip to the front support grip.
			# Following the right hand's interpolated weapon basis instead makes
			# the left wrist sweep across the abdomen on entry and release.
			var support := rig.to_local(controls.to_global(guard_grip))+guard_basis*Vector3(0,-.17,0)-(guard_basis*LEFT_GRIP)*PALM
			var lowered := rig.to_local(controls.to_global(Vector3(-.36,1.16,.02)))
			left_target = lowered.lerp(support,guard_blend)+rig.global_basis.inverse()*controls.global_basis*Vector3(0,0,-sin(guard_blend*PI)*.25)
			left_basis = (source_to_game*Basis(Vector3.FORWARD,Vector3.DOWN,Vector3.LEFT)).slerp(guard_basis*LEFT_GRIP,guard_blend)
		# Keep the supporting elbow outside the ribs. A nearly straight,
		# cross-chest reach otherwise chooses an inward bend through the skin.
		var left_guard_pole := Vector3(-.70,1.65,-.35).lerp(Vector3(0,1.65,-.70),clampf(guard_side,0,1))
		left_pole = left_pole.lerp(rig.to_local(controls.to_global(left_guard_pole)),guard_blend)
	if reference_motion: solve_reference_arm("l",left_target,left_pole,left_basis)
	else: solve_limb("upperarm_l", "lowerarm_l", "hand_l", left_target, left_pole, left_basis)
	var planted_leg_goals := []
	for side in ["l", "r"]:
		var label := "Left" if side == "l" else "Right"
		var boot := controls.get_node(label + "Boot") as Node3D
		var thigh := controls.get_node(label + "Trouser") as Node3D
		var target: Vector3 = boot.position + foot_offsets[side]
		if walking and not choreography.is_empty():
			# Add the authored stance before gait/planting. Replacing the final
			# goal with a static pose would slide feet during guard/held-Art walk.
			target += choreography["left" if side == "l" else "right"]
		target.z += thigh.position.z
		var kneel_amount := clampf(-thigh.rotation.x / 1.15, 0, 1) if clip in ["stagger", "stagger_recover", "deathblow_victim"] else 0.0
		var kneeling := kneel_amount > 0.0
		var foot_pitch := 0.0
		if kneeling:
			target.z += 0.42 * kneel_amount
		elif walking:
			# Slow walks keep a longer ground contact; the return arc lifts toes.
			var cycle := fposmod(phase / TAU + (0.5 if side == "r" else 0.0), 1.0)
			var progress := cycle / duty if cycle < duty else (cycle - duty) / (1.0-duty)
			var distance := lerpf(stride, -stride, progress) if cycle < duty else lerpf(-stride, stride, smoothstep(0, 1, progress))
			target += travel * distance
			if cycle >= duty:
				target.y += sin(progress * PI) * ((lerpf(.07,.16,run_weight) if not guarding else .07) if player_gait else (0.14 if guarding else 0.22)*motion_blend)
				foot_pitch = sin(progress * TAU) * (.16 if player_gait else .28)
			else:
				foot_pitch = lerpf(-0.10, 0.20, progress)
			if moving:
				var desired_contact := controls.to_global(target)
				var previous: float = previous_cycles.get(side, 1.0)
				if cycle < duty:
					if previous >= duty or not contact_points.has(side):
						contact_points[side] = ground_contact(desired_contact, side)
					var planted: Vector3 = contact_points[side]
					# Release a planted foot if a collision/root turn would overextend it.
					if planted.distance_to(desired_contact) < (.32 if player_gait else .65):
						target = controls.to_local(planted)
					else: contact_points[side] = ground_contact(desired_contact, side)
				previous_cycles[side] = cycle
		elif clip == "arsenal/father_vault":
			var vault_phase := clampf(fighter.anim_player.current_animation_position/PlayerArsenal.VAULT_DURATION,0,1)
			var tuck := sin(vault_phase*PI)
			target.y += (.70 if side=="l" else .58)*tuck
			target.z += (.26 if side=="l" else .12)*tuck
			foot_pitch = -.45*tuck
		elif clip == "jump" or (not fighter.presentation_grounded() and (fighter.is_physics_processing() or fighter.network_replica) and not fighter.combat_locked):
			var tuck := clampf(0.35 + fighter.velocity.y / Fighter.JUMP_SPEED * 0.65, 0, 1)
			target.y += (0.24 if side == "l" else 0.12) * tuck
			target.z += (0.22 if side == "l" else -0.14) * tuck
			foot_pitch = -0.3 * tuck + clampf(-fighter.velocity.y / 20.0, 0.0, 0.25)
			if counter_pose_left > 0:
				var kick := sin(counter_pose_left / 0.4 * PI)
				target.z += (-0.30 if side == "r" else 0.18) * kick
				target.y += (0.05 if side == "r" else 0.20) * kick
			if fighter.stomp_pose_left > 0:
				var stomp := sin(clampf(fighter.stomp_pose_left/.35,0,1)*PI)
				target.y -= (.20 if side == "r" else .05)*stomp
				foot_pitch = -.7*stomp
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
		if not choreography.is_empty() and not walking:
			# Authored stance, pivot/lift and replant, followed by the same IK as
			# locomotion. Explicit offsets replace competing control-leg sways.
			target = boot.position+foot_offsets[side]+choreography["left" if side == "l" else "right"]
			foot_pitch = choreography.toes.x if side == "l" else choreography.toes.y
			if str(choreography.name).begins_with("boss_"):
				if boss_foot_serial!=fighter.attack_serial:
					boss_foot_contacts.clear()
					boss_foot_serial = fighter.attack_serial
				var desired := controls.to_global(target)
				var lift: float = choreography["left" if side=="l" else "right"].y
				if not grounded or lift>.025:
					boss_foot_contacts.erase(side)
				else:
					if not boss_foot_contacts.has(side) or (boss_foot_contacts[side] as Vector3).distance_to(desired)>.90:
						boss_foot_contacts[side] = ground_contact(desired,side)
					target = controls.to_local(boss_foot_contacts[side])
			if choreography.name == "stomp" and side == "r" and is_instance_valid(fighter.opponent):
				var head: Vector3 = fighter.opponent.global_position+Vector3.UP*2.15
				var contact := controls.to_local(head)
				var reach := (contact-target).limit_length(.55)
				target += reach*(1.0-smoothstep(.08,.22,.35-fighter.stomp_pose_left))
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
		if player_gait or not choreography.is_empty(): planted_leg_goals.append([side,rig.to_local(controls.to_global(target)),rig.to_local(pole),foot_basis])
	# Closed fingers belong to the base rig, not a procedural hand overlay.
	for side in ["l", "r"]:
		var gripping: bool = side == "r" or fighter.guarding or fighter.attack_left > 0 or fighter.healing_left > 0
		for finger in ["index", "middle", "ring", "pinky", "thumb"]:
			for segment in range(1, 4):
				var id: int = bone_ids.get("%s_0%d_%s" % [finger, segment, side], -1)
				if id < 0: continue
				var base := rig.get_bone_rest(id).basis.get_rotation_quaternion()
				var curl:float= (-.38 if finger=="thumb" else [-.65,-.90,-.65][segment-1]) if gripping else (-.10 if finger=="thumb" else -.12)
				if not fighter.is_player:curl=(-.38 if finger=="thumb" else -.8) if gripping else -.18
				# Pose rotations are relative to rest, which Skeleton3D already applies.
				# Applying rest twice folds the palm/fingers back into the forearm.
				rig.set_bone_pose_rotation(id,Quaternion(Vector3.RIGHT,curl) if fighter.is_player else base*Quaternion(Vector3.RIGHT,curl))
				if oath_equipment != null and gripping:
					# Bone pose rotations are relative to rest; multiplying by the
					# rest basis again opens/twists the supplied finger chains.
					var oath_curl: float = -.45 if finger == "thumb" else [-.85,-1.10,-.80][segment-1]
					rig.set_bone_pose_rotation(id,Quaternion(Vector3.RIGHT,oath_curl))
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
	# Preserve the guard's clearance after local-bone smoothing. Blending the
	# shoulder and elbow rotations separately can send the wrist through ribs.
	if (fighter.is_player and (guard_blend > .001 or player_thrust or fighter.art_preparing or fighter.attack_left>0)) or reference_motion or clip in ["arsenal/father_backstab","arsenal/dragon_flash","arsenal/dragon_flash_slash"]:
		if reference_motion:
			solve_reference_arm("r",right_target,right_pole,right_basis)
			solve_reference_arm("l",left_target,left_pole,left_basis)
		else:
			solve_limb("upperarm_r","lowerarm_r","hand_r",right_target,right_pole,right_basis)
			solve_limb("upperarm_l","lowerarm_l","hand_l",left_target,left_pole,left_basis)
	# Smooth torso/arms without dragging a planted foot behind its world contact.
	for goal in planted_leg_goals:
		var side: String = goal[0]
		solve_limb("thigh_"+side,"calf_"+side,"foot_"+side,goal[1],goal[2],goal[3])
	for name_ in ["pelvis", "spine_01", "hand_r", "hand_l", "foot_l", "foot_r"]:
		last_pose[name_] = rig.get_bone_global_pose(bone_ids[name_])

func solve_reference_arm(side: String, target: Vector3, pole: Vector3, wrist: Basis) -> void:
	# A deep draw can exceed a model's reach. Redirect the forearm in front of
	# the ribs rather than stretching bones or letting a straight arm cross skin.
	var ids: Array[int] = [bone_ids["clavicle_"+side],bone_ids["upperarm_"+side],bone_ids["lowerarm_"+side],bone_ids["hand_"+side]]
	var poses := []
	for id in ids: poses.append(rig.get_bone_pose(id))
	var center := controls.to_local(rig.to_global(rig.get_bone_global_pose(bone_ids.spine_03).origin))+Vector3(0,-.02,0)
	var front := rig.global_basis.inverse()*controls.global_basis*Vector3.FORWARD
	var outside := rig.global_basis.inverse()*controls.global_basis*Vector3(-1 if side=="l" else 1,0,0)
	var best_score := -INF
	var best_poses := []
	for attempt in range(8):
		for i in range(ids.size()):
			rig.set_bone_pose_position(ids[i],poses[i].origin)
			rig.set_bone_pose_rotation(ids[i],poses[i].basis.get_rotation_quaternion())
		var fitted_pole := pole+outside*float(attempt)*.24+front*float(attempt)*.28
		solve_limb("upperarm_"+side,"lowerarm_"+side,"hand_"+side,target+front*attempt*.12,fitted_pole,wrist,.92)
		var elbow := controls.to_local(rig.to_global(rig.get_bone_global_pose(ids[2]).origin))
		var palm := controls.to_local(rig.to_global(rig.get_bone_global_pose(ids[3]).origin))
		var clearance := INF
		for step in range(11):
			clearance = minf(clearance,((elbow.lerp(palm,step/10.0)-center)/Vector3(.29,.36,.23)).length())
		if clearance > best_score:
			best_score = clearance; best_poses.clear()
			for id in ids: best_poses.append(rig.get_bone_pose(id))
		if clearance > 1.10: break
	# A reach-limited final trial can be worse than an earlier valid bend.
	# Retain the best anatomical solution rather than the last attempted one.
	for i in range(ids.size()):
		rig.set_bone_pose_position(ids[i],best_poses[i].origin)
		rig.set_bone_pose_rotation(ids[i],best_poses[i].basis.get_rotation_quaternion())
	set_meta("reference_score_"+side,best_score)

func update_guard_side(delta: float) -> void:
	if not is_zero_approx(guard_side_override):
		guard_side_target = signf(guard_side_override)
	elif is_instance_valid(fighter.opponent):
		var opponent := fighter.opponent
		var incoming := controls.to_local(opponent.global_position)
		if opponent.attack_left > 0:
			if guard_attack_seen != opponent.attack_serial or guard_attacker_seen != opponent.get_instance_id():
				guard_attack_seen = opponent.attack_serial
				guard_attacker_seen = opponent.get_instance_id()
				if is_instance_valid(opponent.sword_pivot): incoming = controls.to_local(opponent.sword_pivot.global_position)
				if absf(incoming.x) > .08: guard_side_target = signf(incoming.x)
		elif absf(incoming.x) > .40:
			guard_side_target = signf(incoming.x)
	# Hysteresis above prevents jitter; crossing guards travels in front of chest.
	guard_side = move_toward(guard_side,guard_side_target,delta*6.0)

func set_global(index: int, pose: Transform3D) -> void:
	if absf(pose.basis.determinant()) < .000001:
		# Interrupted control blends can briefly lose an orientation axis.
		# Retain the current wrist orientation instead of feeding a singular
		# basis into Quaternion and contaminating the whole limb chain.
		pose.basis = rig.get_bone_global_pose(index).basis
	var parent := rig.get_bone_parent(index)
	var local := pose if parent < 0 else rig.get_bone_global_pose(parent).affine_inverse() * pose
	rig.set_bone_pose_position(index, local.origin)
	rig.set_bone_pose_rotation(index, local.basis.orthonormalized().get_rotation_quaternion())

func solve_limb(upper_name: String, lower_name: String, end_name: String, target: Vector3, pole: Vector3, end_basis: Basis, reach_ratio := 1.0) -> void:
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
	var distance := clampf(offset.length(), absf(length_a - length_b) + 0.001, (length_a + length_b - 0.001)*reach_ratio)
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
