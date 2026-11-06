class_name Fighter
extends CharacterBody3D

signal damage_received(amount: float)
signal jumped
signal landed
signal item_feedback(message: String)
signal struck(victim: Fighter, result: String)
signal attack_started(fighter: Fighter, kind: String)
signal staggered(victim: Fighter)
signal lost_heart(victim: Fighter)
signal eliminated(victim: Fighter)

@export_enum("male", "female") var character_variant := "male"
var base_character: BaseCharacterVisual

var hp := CombatRules.MAX_HP
var posture := 0.0
var hearts := CombatRules.STARTING_HEARTS
var guarding := false
var deflect_left := 0.0
var recovery_wait := 0.0
var attack_left := 0.0
var attack_impact_left := 0.0
var attack_done := true
var swing_sound_done := true
var attack_kind := "light"
var opponent: Fighter
var is_player := false
var ai_clock := 0.0
var move_axis := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var sword_pivot: Node3D
var visual: Node3D
var anim_player: AnimationPlayer
var focus := 0.0
var reaction_left := 0.0
var stagger_left := 0.0
var dash_left := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector3.ZERO
var mikiri_left := 0.0
var directional_dash := false
var light_held := false
var light_pending := false
var hold_time := 0.0
var queued_attack := ""
var queue_left := 0.0
var combo_step := 0
var combo_left := 0.0
var ai_attack_step := 0
var katana_model: Node3D
var combat_locked := false
var seal_protected := false
var ai_style := "balanced"
var healing_left := 0.0
var flask_model: MeshInstance3D
var jump_buffer_left := 0.0
var jump_counter_buffer := 0.0
var coyote_left := 0.0
var was_airborne := false
var journal := CombatJournal.new()
var hurt_volume: Area3D
var hit_volume: Area3D
var hit_shape: CollisionShape3D
var max_hp := CombatRules.MAX_HP
var max_posture := CombatRules.MAX_POSTURE
var item_cooldown := 0.0
var pending_item := "vitality_flask"
var buff_id := ""
var buff_left := 0.0
var art_cooldowns := {}
var reversal_left := 0.0
var followup_left := 0.0
var followup_windup := false
var attack_serial := 0
var hit_serial := -1
var jump_counter_serial := -1
var command_sequence := 0
var peril_windup_left := 0.0
var peril_glint_done := false
var target_locked := true
var training_invulnerable := false
var ai_pressure := 1.0
var special_hit_left := 0.0
var knockback_left := 0.0
var knockback_direction := Vector3.ZERO
var forced_motion_last_frame := false
var ai_defense_left := -1.0
var ai_opening_left := 0.0
var ai_planned_attack := "light"
var ai_deflected_serial := -1
var thrust_lunge_left := 0.0
var thrust_lunge_started := false
var attack_direction := Vector3.FORWARD
const JUMP_SPEED := 7.4
const JUMP_BUFFER := 0.18
const COYOTE_TIME := 0.08
const HEAL_DURATION := 1.2
const KATANA = preload("res://assets/weapons/katana.glb")
const STAGGER_DURATION := 1.8
const MOVE_SPEED := 4.0
const ATTACK_REACH := 2.65

func _ready() -> void:
	scale = Vector3.ONE * 1.15
	rng.randomize()
	journal.record("seed", {"seed": rng.seed})
	build_model()
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.9
	collider.position.y = 0.95
	collider.shape = shape
	add_child(collider)
	build_combat_volumes()
	if is_player and GameSession.current().mode in ["campaign", "single_player"]:
		max_hp += PlayerProgress.current().data.upgrades.vitality * 25.0
		max_posture += PlayerProgress.current().data.upgrades.posture * 20.0
	hp = health_cap()

func build_combat_volumes() -> void:
	hurt_volume = Area3D.new()
	hurt_volume.name = "HurtVolume"
	hurt_volume.collision_layer = 2
	hurt_volume.collision_mask = 0
	add_child(hurt_volume)
	hurt_volume.position.y = 1.05
	var hurt := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 2.1
	hurt.shape = capsule
	hurt_volume.add_child(hurt)
	hit_volume = Area3D.new()
	hit_volume.name = "AttackVolume"
	hit_volume.collision_layer = 0
	hit_volume.collision_mask = 2
	add_child(hit_volume)
	hit_shape = CollisionShape3D.new()
	hit_shape.shape = BoxShape3D.new()
	hit_volume.add_child(hit_shape)

func command(action: String, payload: Dictionary = {}) -> bool:
	return submit_command(command_sequence + 1, journal.tick, action, payload)

# Shared input boundary for the offline driver and future trusted host.
# Actor ownership and network clock conversion must be checked by the host.
func submit_command(sequence: int, simulation_tick: int, action: String, payload: Dictionary = {}) -> bool:
	if sequence <= command_sequence or absi(simulation_tick - journal.tick) > 6: return false
	if action not in ["light_down", "light_up", "heavy", "guard_down", "guard_up", "dash", "jump", "art", "item"]: return false
	if action == "dash":
		var direction: Variant = payload.get("direction", Vector2.ZERO)
		if not direction is Vector2 or not direction.is_finite() or direction.length() > 1.01: return false
	if action == "art" and (not payload.get("slot") is int or payload.slot < 0 or payload.slot >= 3): return false
	if action == "item" and (not payload.get("id") is String or not GameSession.current().item_slots.has(payload.id)): return false
	command_sequence = sequence
	journal.record("input", {"sequence": sequence, "input_tick": simulation_tick, "action": action, "payload": payload})
	match action:
		"light_down": begin_light_input()
		"light_up": release_light_input()
		"heavy": start_attack("heavy")
		"guard_down": begin_guard()
		"guard_up": end_guard()
		"dash": return start_dash(payload.get("direction", Vector2.ZERO))
		"jump": return request_jump()
		"art": return use_art(int(payload.slot))
		"item": return begin_use_item(str(payload.id))
	return true

func part(parent: Node3D, name_: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = name_
	var shape := CharacterDetail.shape(name_, size)
	m.mesh = shape.mesh
	m.scale = shape.scale
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	m.material_override = mat
	parent.add_child(m)
	return m

func build_model() -> void:
	visual = Node3D.new()
	visual.name = "EditableLowPolyVisual"
	add_child(visual)
	# These invisible controls preserve combat clip timing while driving the rig.
	var body := Node3D.new()
	body.name = "UpperBody"
	body.position.y = 1.0
	visual.add_child(body)
	for side in ["Left", "Right"]:
		var sign_ := -1.0 if side == "Left" else 1.0
		var arm := Node3D.new()
		arm.name = side + "Arm"
		arm.position = Vector3(sign_ * 0.49, 0.72, 0)
		body.add_child(arm)
		for suffix in ["Trouser", "ShinGuard", "Boot"]:
			var control := Node3D.new()
			control.name = side + suffix
			control.position = Vector3(sign_ * 0.2, 0.52, 0) if suffix == "Trouser" else (Vector3(sign_ * 0.2, 0.36, -0.02) if suffix == "ShinGuard" else Vector3(sign_ * 0.2, 0.1, -0.09))
			visual.add_child(control)
	sword_pivot = Node3D.new()
	sword_pivot.name = "SwordPivot"
	sword_pivot.position = Vector3(0.01, -0.17, -0.05)
	body.get_node("RightArm").add_child(sword_pivot)
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)
	anim_player.animation_finished.connect(_on_animation_finished)
	build_animations()
	anim_player.play("idle")
	base_character = BaseCharacterVisual.new()
	visual.add_child(base_character)
	base_character.setup(self, character_variant)

func animation_track(animation: Animation, path: String, keys: Array) -> void:
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath("EditableLowPolyVisual" + ("" if path.begins_with(":") else "/") + path))
	animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
	for key in keys:
		animation.track_insert_key(track, key[0], key[1])

func build_animations() -> void:
	var library := AnimationLibrary.new()
	# Every clip keys the same joints, keeping transitions and interrupted attacks clean.
	for clip in ["idle", "light", "heavy", "block", "deflect", "parry", "block_hit", "hit", "stagger", "charge", "dash", "mikiri"]:
		var animation := Animation.new()
		var duration := 1.8
		var times: Array = [0.0, 0.9, 1.8]
		var sword: Array = [Vector3(-0.25, 0, -0.12), Vector3(-0.28, 0, -0.12), Vector3(-0.25, 0, -0.12)]
		var torso: Array = [Vector3.ZERO, Vector3(0.015, 0.025, 0), Vector3.ZERO]
		var right: Array = [Vector3(-0.12, 0, 0), Vector3(-0.14, 0, 0), Vector3(-0.12, 0, 0)]
		var left: Array = [Vector3.ZERO, Vector3(-0.03, 0, 0.03), Vector3.ZERO]
		var shift: Array = [Vector3(0, 1, 0), Vector3(0, 1.015, 0), Vector3(0, 1, 0)]
		if clip == "light" or clip == "heavy":
			var heavy: bool = clip == "heavy"
			var profile := CombatRules.attack_profile("heavy" if heavy else "light")
			var impact: float = profile.startup
			duration = impact + profile.recovery
			times = [0.0, impact * 0.65, impact - 0.06, impact, duration]
			sword = [Vector3(-0.25, 0, -0.12), Vector3(0.4, 0.2, -0.5), Vector3(0.55, 0.1, -0.5), Vector3(-1.65, -0.4, 0.55), Vector3(-0.25, 0, -0.12)]
			torso = [Vector3.ZERO, Vector3(-0.12, -0.6 if heavy else -0.4, -0.06), Vector3(-0.12, -0.65 if heavy else -0.42, -0.06), Vector3(0.2, 0.55, 0.06), Vector3.ZERO]
			right = [Vector3(-0.12, 0, 0), Vector3(-1.7 if heavy else -0.8, -0.25, -0.5), Vector3(-1.7 if heavy else -0.8, -0.3, -0.5), Vector3(-0.8, 0.65, 0.3), Vector3(-0.12, 0, 0)]
			left = [Vector3.ZERO, Vector3(-0.9, 0.3, 0.5), Vector3(-0.9, 0.3, 0.5), Vector3(-0.45, -0.25, 0.3), Vector3.ZERO]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.93, 0.08), Vector3(0, 0.93, 0.08), Vector3(0, 0.95, -0.22 if heavy else -0.13), Vector3(0, 1, 0)]
		elif clip in ["block", "deflect", "parry", "block_hit"]:
			duration = 1.2 if clip == "block" else (0.18 if clip == "deflect" else 0.26)
			times = [0.0, duration * 0.35, duration]
			sword = [Vector3(-0.35, 0, 1.0), Vector3(-0.45, 0.1, 1.1), Vector3(-0.35, 0, 1.0)]
			torso = [Vector3(0.06, -0.15, 0), Vector3(0.08, -0.12, 0), Vector3(0.06, -0.15, 0)]
			right = [Vector3(-0.95, 0, -0.22), Vector3(-1.0, 0, -0.22), Vector3(-0.95, 0, -0.22)]
			left = [Vector3(-1.0, -0.3, 0.4), Vector3(-1.04, -0.3, 0.4), Vector3(-1.0, -0.3, 0.4)]
			shift = [Vector3(0, 0.95, 0), Vector3(0, 0.94, 0.02), Vector3(0, 0.95, 0)]
			if clip == "parry" or clip == "block_hit":
				sword[1] = Vector3(-0.75, -0.3, 1.45 if clip == "parry" else 0.75)
				torso[1] = Vector3(-0.16, 0.25 if clip == "parry" else -0.3, -0.08)
				shift[1] = Vector3(0, 0.9, 0.12)
		elif clip == "hit":
			duration = 0.3
			times = [0.0, 0.07, duration]
			torso = [Vector3.ZERO, Vector3(-0.25, 0.2, -0.13), Vector3.ZERO]
			right = [Vector3(-0.12, 0, 0), Vector3(0.2, 0, -0.5), Vector3(-0.12, 0, 0)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.94, 0.12), Vector3(0, 1, 0)]
		elif clip == "stagger":
			duration = STAGGER_DURATION if is_player else CombatRules.DEATHBLOW_WINDOW
			times = [0.0, 0.42, duration]
			torso = [Vector3.ZERO, Vector3(0.65, 0, -0.18), Vector3(0.5, 0, 0.12)]
			right = [Vector3(-0.12, 0, 0), Vector3(0.2, 0, -0.3), Vector3(0.15, 0, -0.2)]
			left = [Vector3.ZERO, Vector3(-0.35, 0, 0.4), Vector3(-0.3, 0, 0.2)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.65, 0.15), Vector3(0, 0.7, 0.1)]
		elif clip == "charge":
			duration = 0.3
			times = [0.0, 0.16, duration]
			sword = [Vector3(-0.25, 0, -0.12), Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, -0.1)]
			right = [Vector3(-0.12, 0, 0), Vector3(-0.35, -0.2, -0.1), Vector3(-0.35, -0.2, -0.1)]
			torso = [Vector3.ZERO, Vector3(0.05, -0.3, 0), Vector3(0.05, -0.3, 0)]
		elif clip == "dash" or clip == "mikiri":
			duration = CombatRules.DASH_DURATION if clip == "dash" else 0.55
			times = [0.0, duration * 0.35, duration]
			torso = [Vector3.ZERO, Vector3(0.4, 0.1, 0), Vector3(0.12, 0, 0)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.78, -0.1), Vector3(0, 0.95, 0)]
			right = [Vector3(-0.12, 0, 0), Vector3(0.4, 0.2, -0.3), Vector3(-0.12, 0, 0)]
			if clip == "mikiri":
				left = [Vector3.ZERO, Vector3(-0.8, 0, 0.5), Vector3.ZERO]
			else:
				times = [0.0, duration * 0.18, duration * 0.5, duration * 0.82, duration]
				shift = [Vector3(0, 1, 0), Vector3(0, 0.88, 0.02), Vector3(0, 0.82, -0.04), Vector3(0, 0.9, -0.03), Vector3(0, 1, 0)]
				torso = [Vector3.ZERO, Vector3(0.25, -0.12, 0), Vector3(0.32, -0.1, 0), Vector3(0.15, 0.04, 0), Vector3.ZERO]
				right = [Vector3(-0.12, 0, 0), Vector3(0.12, -0.12, -0.18), Vector3(0.3, -0.12, -0.2), Vector3(0.1, 0, -0.1), Vector3(-0.12, 0, 0)]
				left = [Vector3.ZERO, Vector3(-0.2, 0.1, 0.2), Vector3(-0.45, 0.2, 0.25), Vector3(-0.2, 0, 0.1), Vector3.ZERO]
				sword = [Vector3(-0.25, 0, -0.12), Vector3(0.55, 0, -0.4), Vector3(0.75, 0, -0.5), Vector3(0.3, 0, -0.3), Vector3(-0.25, 0, -0.12)]
		if clip == "stagger":
			torso = [Vector3.ZERO, Vector3(-0.45, 0, -0.08), Vector3(-0.4, 0, 0.06)]
			right = [Vector3(-0.12, 0, 0), Vector3(0.3, 0.2, -0.25), Vector3(0.2, 0.1, -0.2)]
			left = [Vector3.ZERO, Vector3(0.75, 0.1, 0.3), Vector3(0.65, 0, 0.25)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.52, 0.04), Vector3(0, 0.52, 0.04)]
		animation.length = duration
		if clip in ["idle", "block", "charge"]:
			animation.loop_mode = Animation.LOOP_LINEAR
		var paths := ["UpperBody/RightArm/SwordPivot:rotation", "UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position"]
		var poses := [sword, torso, right, left, shift]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()):
				keys.append([times[j], poses[i][j]])
			animation_track(animation, paths[i], keys)
		animation_track(animation, "UpperBody/RightArm/SwordPivot:position", [[0.0, Vector3(0.01, -0.17, -0.05)], [duration, Vector3(0.01, -0.17, -0.05)]])
		animation_track(animation, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [duration * 0.35, Vector3(-0.2, 0.35, -0.45) if clip == "mikiri" else Vector3(-0.2, 0.1, -0.09)], [duration, Vector3(-0.2, 0.1, -0.09)]])
		if clip == "idle":
			# Deathblow animates the visual root; idle must own its reset too.
			animation_track(animation, ":rotation:x", [[0.0, 0.0], [duration, 0.0]])
			animation_track(animation, ":rotation:z", [[0.0, 0.0], [duration, 0.0]])
			animation_track(animation, ":position", [[0.0, Vector3.ZERO], [duration, Vector3.ZERO]])
		if clip == "stagger":
			for side in [-1.0, 1.0]:
				var label := "Left" if side < 0 else "Right"
				animation_track(animation, label + "Trouser:rotation", [[0, Vector3.ZERO], [0.42, Vector3(-1.15, 0, 0)], [duration, Vector3(-1.15, 0, 0)]])
				animation_track(animation, label + "Trouser:position", [[0, Vector3(side * 0.2, 0.52, 0)], [0.42, Vector3(side * 0.25, 0.36, -0.08)], [duration, Vector3(side * 0.25, 0.36, -0.08)]])
				animation_track(animation, label + "ShinGuard:rotation", [[0, Vector3.ZERO], [0.42, Vector3(1.35, 0, 0)], [duration, Vector3(1.35, 0, 0)]])
				animation_track(animation, label + "ShinGuard:position", [[0, Vector3(side * 0.2, 0.36, -0.02)], [0.42, Vector3(side * 0.25, 0.13, 0.2)], [duration, Vector3(side * 0.25, 0.13, 0.2)]])
		library.add_animation(clip, animation)
	build_utility_animations(library)
	build_deathblow_animations(library)
	build_attack_variations(library)
	build_special_animations(library)
	build_art_animations(library)
	for name_ in library.get_animation_list():
		if name_ == "stagger" or name_ in ["deathblow", "deathblow_victim"]: continue
		var clip := library.get_animation(name_)
		for side in [-1.0, 1.0]:
			var label := "Left" if side < 0 else "Right"
			animation_track(clip, label + "Trouser:rotation", [[0, Vector3.ZERO], [clip.length, Vector3.ZERO]])
			animation_track(clip, label + "Trouser:position", [[0, Vector3(side * 0.2, 0.52, 0)], [clip.length, Vector3(side * 0.2, 0.52, 0)]])
			animation_track(clip, label + "ShinGuard:rotation", [[0, Vector3.ZERO], [clip.length, Vector3.ZERO]])
			animation_track(clip, label + "ShinGuard:position", [[0, Vector3(side * 0.2, 0.36, -0.02)], [clip.length, Vector3(side * 0.2, 0.36, -0.02)]])
	build_stagger_recovery(library)
	build_locomotion(library)
	build_motion_refinements(library)
	if not is_player: build_peril_windups(library)
	anim_player.add_animation_library("", library)

func replace_pose_track(clip: Animation, path: String, keys: Array) -> void:
	var full_path := NodePath("EditableLowPolyVisual/" + path)
	var old := clip.find_track(full_path, Animation.TYPE_VALUE)
	if old >= 0: clip.remove_track(old)
	animation_track(clip, path, keys)
	clip.track_set_interpolation_type(clip.get_track_count() - 1, Animation.INTERPOLATION_CUBIC)

func build_stagger_recovery(library: AnimationLibrary) -> void:
	var source := library.get_animation("stagger")
	var idle := library.get_animation("idle")
	var recovery := Animation.new()
	recovery.length = 0.38
	for index in range(source.get_track_count()):
		var path := source.track_get_path(index)
		var finish_track := idle.find_track(path, Animation.TYPE_VALUE)
		if finish_track < 0: continue
		var start: Variant = source.track_get_key_value(index, source.track_get_key_count(index) - 1)
		var finish: Variant = idle.track_get_key_value(finish_track, 0)
		var track := recovery.add_track(Animation.TYPE_VALUE)
		recovery.track_set_path(track, path)
		for sample in [[0.0, 0.0], [0.10, 0.15], [0.28, 0.85], [0.38, 1.0]]:
			var value: Variant = start.lerp(finish, sample[1]) if start is Vector3 else lerpf(start, finish, sample[1])
			recovery.track_insert_key(track, sample[0], value)
	library.add_animation("stagger_recover", recovery)

func build_art_animations(library: AnimationLibrary) -> void:
	for pair in [["art_whirlwind", "spin"], ["art_gale", "thrust"], ["art_descent", "heavy"], ["art_flow", "light"], ["art_reversal", "parry"], ["flow_return", "light_reverse"]]:
		var clip := library.get_animation(pair[1]).duplicate(true) as Animation
		var duration := 0.45 if pair[0] == "art_reversal" else (clip.length if pair[0] == "flow_return" else float(CombatRules.attack_profile(pair[0]).startup + CombatRules.attack_profile(pair[0]).recovery))
		var original_duration := clip.length
		clip.length = duration
		for track in range(clip.get_track_count()):
			for key in range(clip.track_get_key_count(track)):
				var time := clip.track_get_key_time(track, key)
				if pair[0] == "art_flow":
					if is_equal_approx(time, original_duration): clip.track_set_key_time(track, key, duration)
				else: clip.track_set_key_time(track, key, time * duration / original_duration)
		var profile := CombatRules.attack_profile(pair[0])
		var impact := minf(duration * 0.8, float(profile.startup))
		if pair[0] == "art_gale":
			replace_pose_track(clip, "UpperBody:position", [[0, Vector3(0, 1, 0)], [impact * 0.7, Vector3(0, 0.86, 0.15)], [impact, Vector3(0, 0.95, -0.28)], [duration, Vector3(0, 1, 0)]])
		elif pair[0] == "art_descent":
			replace_pose_track(clip, "UpperBody:position", [[0, Vector3(0, 1, 0)], [impact * 0.75, Vector3(0, 1.04, 0.08)], [impact, Vector3(0, 0.75, -0.20)], [duration, Vector3(0, 1, 0)]])
			replace_pose_track(clip, "UpperBody/RightArm:rotation", [[0, Vector3(-0.12, 0, 0)], [impact * 0.75, Vector3(-2.5, -0.1, -0.2)], [impact, Vector3(-0.5, 0, 0)], [duration, Vector3(-0.12, 0, 0)]])
		elif pair[0] == "art_whirlwind":
			replace_pose_track(clip, "UpperBody:rotation", [[0, Vector3(0, 0, 0)], [impact, Vector3(0.12, -PI, 0)], [duration, Vector3(0, -TAU, 0)]])
			replace_pose_track(clip, "UpperBody:position", [[0, Vector3(0, 1, 0)], [impact, Vector3(0, 0.84, 0)], [duration, Vector3(0, 1, 0)]])
		elif pair[0] == "art_reversal":
			replace_pose_track(clip, "UpperBody:rotation", [[0, Vector3(0.04, -0.35, 0)], [0.22, Vector3(0.02, -0.25, 0)], [duration, Vector3(0.04, -0.35, 0)]])
		library.add_animation(pair[0], clip)

func build_locomotion(library: AnimationLibrary) -> void:
	for guarded in [false, true]:
		var source := library.get_animation("block" if guarded else "idle")
		var clip := source.duplicate(true) as Animation
		clip.length = 0.9 if guarded else 0.72
		clip.loop_mode = Animation.LOOP_LINEAR
		for track in range(clip.get_track_count()):
			for key in range(clip.track_get_key_count(track)):
				clip.track_set_key_time(track, key, source.track_get_key_time(track, key) * clip.length / source.length)
		var hips := []
		var torso := []
		var right := []
		var left := []
		for sample in range(9):
			var phase := float(sample) / 8 * TAU
			var time := float(sample) / 8 * clip.length
			hips.append([time, Vector3(0, (0.97 if guarded else 1.0) - (1 - cos(phase * 2)) * 0.013, 0)])
			torso.append([time, Vector3(0.06 if guarded else 0.035, sin(phase) * (0.025 if guarded else 0.055), sin(phase) * 0.018)])
			right.append([time, Vector3(-0.95 if guarded else -0.12 + sin(phase) * 0.07, 0, -0.22 if guarded else -0.025)])
			left.append([time, Vector3(-1.0 if guarded else -sin(phase) * 0.15, -0.3 if guarded else 0, 0.4 if guarded else 0.02)])
		replace_pose_track(clip, "UpperBody:position", hips)
		replace_pose_track(clip, "UpperBody:rotation", torso)
		replace_pose_track(clip, "UpperBody/RightArm:rotation", right)
		replace_pose_track(clip, "UpperBody/LeftArm:rotation", left)
		library.add_animation("guard_walk" if guarded else "walk", clip)

func build_peril_windups(library: AnimationLibrary) -> void:
	for kind in ["thrust", "spin", "sweep", "grab", "art_gale"]:
		var source_name: String = "thrust" if kind == "art_gale" else kind
		var source := library.get_animation(source_name)
		var clip := source.duplicate(true) as Animation
		var rate := 0.55 if kind == "thrust" else 1.0
		var windup := CombatRules.peril_windup(kind)
		clip.length = windup + source.length / rate
		for track in range(source.get_track_count()):
			var count := source.track_get_key_count(track)
			if count == 0: continue
			# Establish the recognizable ready pose in 120ms, hold, then strike.
			var ready_pose: Variant = source.track_get_key_value(track, mini(1, count - 1))
			for key in range(count - 1, -1, -1): clip.track_remove_key(track, key)
			clip.track_insert_key(track, 0.0, source.track_get_key_value(track, 0))
			clip.track_insert_key(track, 0.12, ready_pose)
			clip.track_insert_key(track, windup, ready_pose)
			for key in range(1, count):
				clip.track_insert_key(track, windup + source.track_get_key_time(track, key) / rate, source.track_get_key_value(track, key))
		library.add_animation("peril_" + kind, clip)

func restore_standing_pose() -> void:
	# Stop the outgoing root-motion tracks before restoring transforms. Blending
	# from the corpse clip otherwise reapplies its last 90-degree root rotation.
	anim_player.stop()
	visual.position = Vector3.ZERO
	visual.rotation.x = 0.0
	visual.rotation.z = 0.0
	visual.get_node("UpperBody").rotation = Vector3.ZERO
	anim_player.play("idle", 0.0)
	anim_player.advance(0.0)
	if is_instance_valid(base_character): base_character.pose_driver.reset_blend()

func build_special_animations(library: AnimationLibrary) -> void:
	for kind in ["aerial", "sweep", "grab"]:
		var profile := CombatRules.attack_profile(kind)
		var impact: float = profile.startup
		var duration: float = impact + profile.recovery
		var clip := Animation.new()
		clip.length = duration
		var torso := Vector3(0.35, -0.3, 0)
		var right := Vector3(-1.3, 0, -0.45)
		var left := Vector3(-0.8, 0.2, 0.3)
		var shift := Vector3(0, 0.85, 0)
		var sword := Vector3(-0.5, 0, -0.8)
		if kind == "sweep":
			torso = Vector3(0.45, -1.1, 0)
			right = Vector3(0.3, -0.8, -0.7)
			shift = Vector3(0, 0.55, 0)
			sword = Vector3(0, 0, -1.4)
		elif kind == "grab":
			torso = Vector3(0.1, 0, 0)
			right = Vector3(0.3, 0.4, -0.8)
			left = Vector3(-1.45, 0, 0.1)
			sword = Vector3(0.7, 0, -1.8)
		var poses := {"UpperBody:rotation": [Vector3.ZERO, torso, Vector3(0.4, 0.65, 0), Vector3.ZERO], "UpperBody/RightArm:rotation": [Vector3(-0.12, 0, 0), right, Vector3(-1.0, 0.5, 0.2), Vector3(-0.12, 0, 0)], "UpperBody/LeftArm:rotation": [Vector3.ZERO, left, left, Vector3.ZERO], "UpperBody:position": [Vector3(0, 1, 0), shift, shift, Vector3(0, 1, 0)], "UpperBody/RightArm/SwordPivot:rotation": [Vector3(-0.25, 0, -0.12), sword, Vector3(-1.0, 0, 0.8), Vector3(-0.25, 0, -0.12)]}
		var times := [0.0, impact * 0.7, impact, duration]
		for path in poses:
			var keys := []
			for i in range(4): keys.append([times[i], poses[path][i]])
			animation_track(clip, path, keys)
		animation_track(clip, "UpperBody/RightArm/SwordPivot:position", [[0, Vector3(0.01, -0.17, -0.05)], [duration, Vector3(0.01, -0.17, -0.05)]])
		animation_track(clip, "LeftBoot:position", [[0, Vector3(-0.2, 0.1, -0.09)], [duration, Vector3(-0.2, 0.1, -0.09)]])
		library.add_animation(kind, clip)

func build_attack_variations(library: AnimationLibrary) -> void:
	for kind in ["light", "light_reverse", "advancing", "retreat", "spin", "thrust", "cross_cut", "rising_cut", "overhead_cut", "double_cut"]:
		var profile := CombatRules.attack_profile(kind)
		var impact: float = profile.startup
		var duration: float = impact + profile.recovery
		var times: Array = [0.0, impact * 0.65, impact - 0.04, impact, duration]
		var sign_: float = -1.0 if kind == "light_reverse" else 1.0
		var sword: Array = [Vector3(-0.25, 0, -0.12), Vector3(0.25, 0, -1.0 * sign_), Vector3(0.3, 0, -1.0 * sign_), Vector3(-1.0, 0, 1.0 * sign_), Vector3(-0.25, 0, -0.12)]
		var torso: Array = [Vector3.ZERO, Vector3(-0.1, -0.4 * sign_, 0), Vector3(-0.1, -0.45 * sign_, 0), Vector3(0.16, 0.45 * sign_, 0), Vector3.ZERO]
		var right: Array = [Vector3(-0.12, 0, 0), Vector3(-0.5, -0.3 * sign_, -0.3 * sign_), Vector3(-0.5, -0.3 * sign_, -0.3 * sign_), Vector3(-0.8, 0.3 * sign_, 0.1), Vector3(-0.12, 0, 0)]
		var left: Array = [Vector3.ZERO, Vector3(-0.8, 0.3, 0.5), Vector3(-0.8, 0.3, 0.5), Vector3(-0.4, -0.2, 0.2), Vector3.ZERO]
		var shift: Array = [Vector3(0, 1, 0), Vector3(0, 0.95, 0.06), Vector3(0, 0.95, 0.06), Vector3(0, 0.94, -0.18), Vector3(0, 1, 0)]
		var grip: Array = [Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05)]
		if kind == "spin":
			torso = [Vector3.ZERO, Vector3(0.04, -2.0, 0), Vector3(0.08, -4.2, 0), Vector3(0.12, -TAU, 0), Vector3(0, -TAU, 0)]
			right = [Vector3(-0.12, 0, 0), Vector3(-0.4, 0, -0.9), Vector3(-0.4, 0, -0.9), Vector3(-0.4, 0, -0.9), Vector3(-0.12, 0, 0)]
			sword = [Vector3(-0.25, 0, -0.12), Vector3(-0.8, 0, -0.8), Vector3(-0.8, 0, -0.8), Vector3(-0.8, 0, -0.8), Vector3(-0.25, 0, -0.12)]
		elif kind == "thrust":
			sword = [Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, 0), Vector3(-0.25, 0, -0.12)]
			right = [Vector3(-0.35, 0, 0), Vector3(-0.35, -0.2, 0), Vector3(-0.35, -0.2, 0), Vector3(-0.35, 0, 0), Vector3(-0.12, 0, 0)]
			torso = [Vector3(0, -0.25, 0), Vector3(0, -0.35, 0), Vector3(0, -0.35, 0), Vector3(0.18, 0.15, 0), Vector3.ZERO]
			grip = [Vector3(0.01, -0.1, 0.12), Vector3(0.01, -0.1, 0.2), Vector3(0.01, -0.1, 0.2), Vector3(0.01, -0.08, -0.48), Vector3(0.01, -0.17, -0.05)]
		elif kind == "cross_cut":
			sword[1] = Vector3(0.55, -0.25, -1.4)
			sword[2] = sword[1]
			sword[3] = Vector3(-1.2, 0.3, 1.35)
			right[1] = Vector3(-1.05, -0.45, -0.5)
			right[2] = right[1]
			torso[1] = Vector3(-0.06, -0.65, -0.09)
			torso[2] = torso[1]
		elif kind == "rising_cut":
			sword = [Vector3(-0.25, 0, -0.12), Vector3(1.2, 0, 0.65), Vector3(1.2, 0, 0.65), Vector3(-1.3, 0, -0.9), Vector3(-0.25, 0, -0.12)]
			right = [right[0], Vector3(0.3, -0.25, 0.3), Vector3(0.3, -0.25, 0.3), Vector3(-1.6, 0.3, -0.3), right[4]]
			shift[1] = Vector3(0, 0.83, 0.04)
			shift[2] = shift[1]
			shift[3] = Vector3(0, 1.04, -0.1)
		elif kind == "overhead_cut":
			sword = [sword[0], Vector3(0.6, 0, -0.1), Vector3(0.7, 0, -0.1), Vector3(-1.8, 0, 0.1), sword[4]]
			right = [right[0], Vector3(-2.0, 0, -0.15), Vector3(-2.1, 0, -0.15), Vector3(-0.5, 0, 0), right[4]]
			torso = [Vector3.ZERO, Vector3(-0.14, -0.08, 0), Vector3(-0.14, -0.08, 0), Vector3(0.32, 0.1, 0), Vector3.ZERO]
		var animation := Animation.new()
		animation.length = duration
		var paths := ["UpperBody/RightArm/SwordPivot:rotation", "UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position", "UpperBody/RightArm/SwordPivot:position"]
		var poses := [sword, torso, right, left, shift, grip]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()): keys.append([times[j], poses[i][j]])
			animation_track(animation, paths[i], keys)
		animation_track(animation, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [duration, Vector3(-0.2, 0.1, -0.09)]])
		if library.has_animation(kind): library.remove_animation(kind)
		library.add_animation(kind, animation)

func build_utility_animations(library: AnimationLibrary) -> void:
	for kind in ["jump", "heal"]:
		var clip := Animation.new()
		clip.length = 0.7 if kind == "jump" else HEAL_DURATION
		var times := [0.0, 0.12, 0.35, 0.7] if kind == "jump" else [0.0, 0.25, 0.9, HEAL_DURATION]
		var torso := [Vector3.ZERO, Vector3(0.2, 0, 0), Vector3(0.1, 0, 0), Vector3.ZERO]
		var right := [Vector3(-0.12, 0, 0), Vector3(-0.6, 0, -0.4), Vector3(-0.35, 0, -0.2), Vector3(-0.12, 0, 0)]
		var left := [Vector3.ZERO, Vector3(-0.6, 0, 0.4), Vector3(-0.35, 0, 0.2), Vector3.ZERO]
		var shift := [Vector3(0, 1, 0), Vector3(0, 0.85, 0), Vector3(0, 0.93, 0), Vector3(0, 1, 0)]
		if kind == "heal":
			torso = [Vector3.ZERO, Vector3(-0.08, 0.1, 0), Vector3(-0.08, 0.1, 0), Vector3.ZERO]
			right = [Vector3(-0.12, 0, 0), Vector3(0.2, 0, -0.2), Vector3(0.2, 0, -0.2), Vector3(-0.12, 0, 0)]
			left = [Vector3.ZERO, Vector3(-2.4, 0, 0.65), Vector3(-2.4, 0, 0.65), Vector3.ZERO]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.96, 0), Vector3(0, 0.96, 0), Vector3(0, 1, 0)]
		var paths := ["UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position"]
		var poses := [torso, right, left, shift]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()): keys.append([times[j], poses[i][j]])
			animation_track(clip, paths[i], keys)
		animation_track(clip, "UpperBody/RightArm/SwordPivot:rotation", [[0.0, Vector3(-0.25, 0, -0.12)], [clip.length, Vector3(-0.25, 0, -0.12)]])
		animation_track(clip, "UpperBody/RightArm/SwordPivot:position", [[0.0, Vector3(0.01, -0.17, -0.05)], [clip.length, Vector3(0.01, -0.17, -0.05)]])
		animation_track(clip, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [clip.length, Vector3(-0.2, 0.1, -0.09)]])
		library.add_animation(kind, clip)

func request_jump() -> bool:
	if not is_on_floor() or jump_buffer_left > 0: jump_counter_buffer = 0.28
	if special_hit_left > 0: return false
	if has_peril_armor(): return false
	if try_jump_counter(): return true
	if combat_locked or hearts <= 0 or stagger_left > 0.0 or reaction_left > 0.0 or dash_left > 0.0 or healing_left > 0.0: return false
	jump_buffer_left = JUMP_BUFFER
	return true

func health_cap() -> float:
	return max_hp * (0.65 if buff_id == "blood_oath_sugar" and buff_left > 0 else 1.0)

func begin_heal() -> bool:
	return begin_use_item("vitality_flask")

func begin_use_item(id: String) -> bool:
	if not is_player or not journal.can_act(self) or item_cooldown > 0 or not SkillCatalog.ITEMS.has(id): return false
	if id == "vitality_flask" and hp >= health_cap():
		item_feedback.emit("HEALTH FULL")
		return false
	if id == "steadfast_charm" and posture <= 0:
		item_feedback.emit("POSTURE CLEAR")
		return false
	if GameSession.current().available_item(id) <= 0:
		item_feedback.emit("NO " + str(SkillCatalog.ITEMS[id].short))
		return false
	clear_actions()
	end_guard()
	pending_item = id
	healing_left = float(SkillCatalog.ITEMS[id].cast)
	recovery_wait = CombatRules.POSTURE_DELAY
	flask_model.show()
	anim_player.play("heal", 0.06, HEAL_DURATION / healing_left)
	journal.record("item_begin", {"item": id})
	return true

func finish_heal() -> void:
	flask_model.hide()
	if combat_locked or hearts <= 0: return
	if pending_item == "vitality_flask" and hp >= health_cap(): return
	var error := GameSession.current().activate_item(pending_item)
	if error == OK:
		item_cooldown = SkillCatalog.ITEM_COOLDOWN
		match pending_item:
			"vitality_flask": hp = minf(health_cap(), hp + rng.randi_range(180, 220))
			"steadfast_charm": posture = maxf(0.0, posture - rng.randi_range(120, 160))
			"crimson_sugar", "blood_oath_sugar":
				buff_id = pending_item
				buff_left = 10.0 if buff_id == "blood_oath_sugar" else SkillCatalog.BUFF_DURATION
				hp = minf(hp, health_cap())
		journal.record("item_confirm", {"item": pending_item, "sequence": GameSession.current().confirmed_sequence})
		item_feedback.emit(str(SkillCatalog.ITEMS[pending_item].short) + " ACTIVATED")
	else:
		item_feedback.emit("NO STOCK" if error == ERR_UNAVAILABLE else "SAVE FAILED - ITEM CANCELLED")
	anim_player.play("idle", 0.1)

func use_art(slot: int) -> bool:
	var slots := GameSession.current().art_slots
	if slot < 0 or slot >= slots.size(): return false
	return activate_art(str(slots[slot]))

func activate_art(id: String) -> bool:
	if not SkillCatalog.ARTS.has(id) or not journal.can_act(self): return false
	var session := GameSession.current()
	if not session.art_slots.has(id): return false
	if session.mode not in ["test", "tutorial"] and not PlayerProgress.current().data.owned_arts.has(id): return false
	var art: Dictionary = SkillCatalog.ARTS[id]
	if focus < float(art.focus) or float(art_cooldowns.get(id, 0)) > 0:
		item_feedback.emit("ART NOT READY / BUILD FOCUS BY DEFLECTING")
		return false
	focus -= float(art.focus)
	art_cooldowns[id] = float(art.cooldown)
	journal.record("art", {"id": id, "focus": focus})
	if id == "ash_reversal":
		cancel_light_input()
		begin_guard()
		anim_player.play("art_reversal", 0.08)
		deflect_left = 0.45
		reversal_left = 0.45
	else: start_attack(str(art.attack))
	return true

func try_jump_counter() -> bool:
	if opponent == null or not journal.can_act(self) or is_on_floor(): return false
	if opponent.attack_kind != "sweep" or opponent.attack_left <= 0 or jump_counter_serial == opponent.attack_serial: return false
	var offset := global_position - opponent.global_position
	if Vector2(offset.x, offset.z).length() > 3.4 or offset.y < 0.12 or offset.y > 2.7: return false
	jump_counter_serial = opponent.attack_serial
	jump_counter_buffer = 0.0
	velocity.y = JUMP_SPEED * 0.8
	opponent.clear_actions()
	opponent.guarding = false
	opponent.reaction_left = 0.55
	opponent.anim_player.play("hit", 0.06)
	opponent.posture = minf(opponent.max_posture, opponent.posture + 160.0)
	opponent.recovery_wait = CombatRules.POSTURE_DELAY
	if opponent.posture >= opponent.max_posture: opponent.begin_stagger()
	focus = minf(100.0, focus + 15.0)
	CombatEffects.burst(get_parent(), opponent.global_position + Vector3.UP, "MIKIRI")
	item_feedback.emit("JUMP COUNTER")
	journal.record("jump_counter", {"attack": jump_counter_serial})
	return true

func build_deathblow_animations(library: AnimationLibrary) -> void:
	var times: Array = [0.0, 0.28, 0.60, 0.90, 1.15, 1.60, 2.40]
	for victim in [false, true]:
		var clip := Animation.new()
		clip.length = 2.4
		var sword: Array = [Vector3(-0.25, 0, -0.12), Vector3(-1.1, 0, -0.15), Vector3(-1.2, 0, -0.1), Vector3(-1.0, 0, 0), Vector3(-1.0, 0, 0), Vector3(-0.5, 0, -0.2), Vector3(-0.25, 0, -0.12)]
		var right: Array = [Vector3(-0.12, 0, 0), Vector3(-0.35, -0.3, -0.12), Vector3(-0.35, -0.3, -0.12), Vector3(-0.65, 0.1, 0), Vector3(-0.65, 0.1, 0), Vector3(-0.3, 0.15, -0.1), Vector3(-0.12, 0, 0)]
		var left: Array = [Vector3.ZERO, Vector3(1.25, 0.25, 0.35), Vector3(1.55, 0.25, 0.35), Vector3(1.4, 0.2, 0.3), Vector3(0.9, 0, 0.3), Vector3(0.35, 0, 0.2), Vector3.ZERO]
		var torso: Array = [Vector3.ZERO, Vector3(0.06, -0.25, 0), Vector3(0.1, -0.4, 0), Vector3(-0.28, 0.18, 0), Vector3(-0.16, 0.25, 0), Vector3(0.05, 0.1, 0), Vector3.ZERO]
		var shift: Array = [Vector3(0, 1, 0), Vector3(0, 0.93, 0.04), Vector3(0, 0.9, 0.08), Vector3(0, 0.76, -0.18), Vector3(0, 0.8, -0.18), Vector3(0, 0.95, 0.04), Vector3(0, 1, 0)]
		var grip: Array = [Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.1, 0.2), Vector3(0.01, -0.1, 0.3), Vector3(0.01, -0.1, -0.48), Vector3(0.01, -0.1, -0.48), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05)]
		if victim:
			sword = [Vector3(-0.25, 0, -0.12), Vector3(0.1, 0, -0.6), Vector3(0.1, 0, -0.6), Vector3(0.3, 0, -1.0), Vector3(0.4, 0, -1.2), Vector3(0.2, 0, -1.2), Vector3(0.2, 0, -1.2)]
			right = [Vector3.ZERO, Vector3(0.1, 0, -0.1), Vector3(0.1, 0, -0.1), Vector3(0.4, 0, -0.3), Vector3(0.5, 0, -0.4), Vector3(0.2, 0, -0.6), Vector3(0.2, 0, -0.6)]
			left = [Vector3.ZERO, Vector3(-0.35, 0, 0.3), Vector3(-0.35, 0, 0.3), Vector3(-0.7, 0, 0.5), Vector3(-0.6, 0, 0.5), Vector3(0.1, 0, 0.5), Vector3(0.1, 0, 0.5)]
			torso = [Vector3.ZERO, Vector3(0.35, 0, -0.08), Vector3(0.35, 0, -0.08), Vector3(-0.2, 0, 0.12), Vector3(-0.15, 0, 0.1), Vector3.ZERO, Vector3.ZERO]
			shift = [Vector3(0, 0.52, 0.04), Vector3(0, 0.52, 0.04), Vector3(0, 0.52, 0.04), Vector3(0, 0.58, 0.08), Vector3(0, 0.65, 0.1), Vector3(0, 0.8, 0), Vector3(0, 0.8, 0)]
			grip = []
			for _time in times: grip.append(Vector3(0.01, -0.17, -0.05))
		var paths := ["UpperBody/RightArm/SwordPivot:rotation", "UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position", "UpperBody/RightArm/SwordPivot:position"]
		var poses := [sword, torso, right, left, shift, grip]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()): keys.append([times[j], poses[i][j]])
			animation_track(clip, paths[i], keys)
		animation_track(clip, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [2.4, Vector3(-0.2, 0.1, -0.09)]])
		for side in [-1.0, 1.0]:
			var leg_name := "Left" if side < 0 else "Right"
			if victim:
				animation_track(clip, leg_name + "Trouser:rotation", [[0, Vector3(-1.15, 0, 0)], [0.9, Vector3(-1.15, 0, 0)], [1.7, Vector3(-0.35, 0, 0)], [2.4, Vector3(-0.35, 0, 0)]])
				animation_track(clip, leg_name + "Trouser:position", [[0, Vector3(side * 0.25, 0.36, -0.08)], [1.15, Vector3(side * 0.25, 0.36, -0.08)], [2.4, Vector3(side * 0.2, 0.4, 0)]])
				animation_track(clip, leg_name + "ShinGuard:rotation", [[0, Vector3(1.35, 0, 0)], [1.15, Vector3(1.35, 0, 0)], [2.4, Vector3(0.35, 0, 0)]])
				animation_track(clip, leg_name + "ShinGuard:position", [[0, Vector3(side * 0.25, 0.13, 0.2)], [1.15, Vector3(side * 0.25, 0.13, 0.2)], [2.4, Vector3(side * 0.2, 0.2, 0.2)]])
			else:
				animation_track(clip, leg_name + "Trouser:rotation", [[0, Vector3.ZERO], [0.28, Vector3(-0.3 if side < 0 else 0.1, 0, 0)], [0.9, Vector3(-0.4 if side < 0 else 0.1, 0, 0)], [2.4, Vector3.ZERO]])
				animation_track(clip, leg_name + "Trouser:position", [[0, Vector3(side * 0.2, 0.52, 0)], [0.28, Vector3(side * 0.2, 0.48, -0.18 if side < 0 else 0.12)], [1.15, Vector3(side * 0.2, 0.48, -0.18 if side < 0 else 0.12)], [2.4, Vector3(side * 0.2, 0.52, 0)]])
				animation_track(clip, leg_name + "ShinGuard:rotation", [[0, Vector3.ZERO], [2.4, Vector3.ZERO]])
				animation_track(clip, leg_name + "ShinGuard:position", [[0, Vector3(side * 0.2, 0.36, -0.02)], [2.4, Vector3(side * 0.2, 0.36, -0.02)]])
		if victim:
			# Roll the entire silhouette onto its back and hold the final pose.
			animation_track(clip, ":rotation:x", [[0.0, 0.0], [0.9, 0.0], [1.15, 0.25], [1.7, PI * 0.5], [2.4, PI * 0.5]])
			animation_track(clip, ":position:y", [[0.0, 0.0], [1.15, 0.0], [1.7, 0.25], [2.4, 0.25]])
		library.add_animation("deathblow_victim" if victim else "deathblow", clip)

func lock_for_deathblow(victim: bool) -> void:
	clear_actions()
	combat_locked = true
	guarding = false
	deflect_left = 0.0
	stagger_left = 0.0
	reaction_left = 0.0
	velocity = Vector3.ZERO
	move_axis = Vector2.ZERO
	anim_player.stop()
	visual.rotation.x = 0.0
	visual.rotation.z = 0.0
	visual.position = Vector3.ZERO
	visual.get_node("UpperBody").rotation.y = 0.0
	anim_player.play("deathblow_victim" if victim else "deathblow")
	anim_player.advance(0.0)

func _on_animation_finished(clip: StringName) -> void:
	if clip in ["spin", "peril_spin", "art_whirlwind"]: visual.get_node("UpperBody").rotation.y = 0.0
	if not combat_locked and hearts > 0 and attack_left <= 0.0 and stagger_left <= 0.0 and not light_pending and healing_left <= 0.0:
		anim_player.play("block" if guarding else "idle", 0.08)

func reset_for_practice() -> void:
	combat_locked = false
	visual.rotation.x = 0.0
	visual.rotation.z = 0.0
	visual.position = Vector3.ZERO
	clear_actions()
	buff_id = ""
	buff_left = 0.0
	item_cooldown = 0.0
	art_cooldowns.clear()
	reversal_left = 0.0
	jump_counter_serial = -1
	jump_counter_buffer = 0.0
	hit_serial = -1
	was_airborne = false
	dash_cooldown = 0.0
	combo_step = 0
	combo_left = 0.0
	ai_attack_step = 0
	ai_defense_left = -1
	ai_opening_left = 0.0
	ai_deflected_serial = -1
	hp = health_cap()
	posture = 0.0
	hearts = CombatRules.STARTING_HEARTS
	focus = 0.0
	attack_left = 0.0
	attack_done = true
	reaction_left = 0.0
	stagger_left = 0.0
	recovery_wait = 0.0
	ai_clock = 0.7
	guarding = false
	deflect_left = 0.0
	velocity = Vector3.ZERO
	move_axis = Vector2.ZERO
	if anim_player != null: restore_standing_pose()

func _physics_process(delta: float) -> void:
	journal.step(self, delta)
	if combat_locked or hearts <= 0: return
	# Posture can also arrive from counters, effects or restored state. Crossing
	# its cap creates a stagger opportunity; it never spends a heart by itself.
	if hp > 0 and posture >= max_posture and stagger_left <= 0:
		begin_stagger()
	special_hit_left = maxf(0.0, special_hit_left - delta)
	if global_position.y < -8.0:
		clear_actions()
		velocity = Vector3.ZERO
		global_position = Vector3(0, 0.3, 0)
		restore_standing_pose()
		receive_attack({"hp": health_cap() * 0.1, "posture": 80.0}, "fall")
		if is_player: item_feedback.emit("FALL / RETURNED TO SAFE GROUND")
		if combat_locked or hearts <= 0: return
	peril_windup_left = maxf(0.0, peril_windup_left - delta)
	item_cooldown = maxf(0.0, item_cooldown - delta)
	reversal_left = maxf(0.0, reversal_left - delta)
	for id in art_cooldowns: art_cooldowns[id] = maxf(0.0, float(art_cooldowns[id]) - delta)
	buff_left = maxf(0.0, buff_left - delta)
	if buff_left <= 0: buff_id = ""
	if followup_left > 0:
		followup_left -= delta
		if followup_left <= 0.18 and not followup_windup and attack_left > 0 and reaction_left <= 0:
			followup_windup = true
			anim_player.play("flow_return" if attack_kind == "art_flow" else "light_reverse", 0.05)
		if followup_left <= 0 and attack_left > 0 and reaction_left <= 0:
			hit_serial = -1
			swing_sound_done = false
			resolve_attack()
	jump_counter_buffer = maxf(0.0, jump_counter_buffer - delta)
	if jump_counter_buffer > 0: try_jump_counter()
	jump_buffer_left = maxf(0.0, jump_buffer_left - delta)
	coyote_left = COYOTE_TIME if is_on_floor() else maxf(0.0, coyote_left - delta)
	if jump_buffer_left > 0.0 and coyote_left > 0.0 and stagger_left <= 0.0 and healing_left <= 0.0:
		velocity.y = JUMP_SPEED
		jump_buffer_left = 0.0
		coyote_left = 0.0
		if attack_left <= 0.0 and not guarding and reaction_left <= 0.0: anim_player.play("jump", 0.04)
		CombatAudio.play("dash", -6.0, 1.12)
		jumped.emit()
	if healing_left > 0.0:
		healing_left = maxf(0.0, healing_left - delta)
		if healing_left <= 0.0: finish_heal()
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	mikiri_left = maxf(0.0, mikiri_left - delta)
	combo_left = maxf(0.0, combo_left - delta)
	queue_left = maxf(0.0, queue_left - delta)
	if queue_left <= 0.0: queued_attack = ""
	if stagger_left > 0.0:
		stagger_left = maxf(0.0, stagger_left - delta)
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * delta
		move_and_slide()
		if stagger_left <= 0.0:
			posture = 0.0 if is_player else max_posture * 0.75
			recovery_wait = CombatRules.POSTURE_DELAY
			anim_player.play("stagger_recover", 0.0)
		return
	reaction_left = maxf(0.0, reaction_left - delta)
	deflect_left = maxf(0.0, deflect_left - delta)
	recovery_wait = maxf(0.0, recovery_wait - delta)
	if light_pending and light_held:
		if attack_left <= 0.0 and anim_player.current_animation != "charge":
			anim_player.play("charge", 0.04)
		hold_time += delta
		if hold_time >= CombatRules.HOLD_THRUST_TIME:
			light_pending = false
			request_attack("thrust")
	if attack_left > 0 and not attack_done and not peril_glint_done and attack_impact_left - delta <= CombatRules.glint_lead(attack_kind) and not CombatRules.warning_type(attack_kind).is_empty():
		peril_glint_done = true
		CombatEffects.weapon_glint(katana_model)
	if attack_left > 0 and attack_kind == "thrust" and not thrust_lunge_started and attack_impact_left - delta <= 0.12:
		thrust_lunge_started = true
		thrust_lunge_left = CombatRules.DASH_DURATION if is_player else 0.16
	if attack_left > 0:
		attack_left = maxf(0.0, attack_left - delta)
		attack_impact_left -= delta
		if not attack_done and not swing_sound_done and attack_impact_left <= 0.055:
			play_swing_sound()
		if not attack_done and attack_impact_left <= 0.0:
			attack_done = true
			resolve_attack()
	if attack_left <= 0.0 and queued_attack != "" and reaction_left <= 0.0:
		var next := queued_attack
		queued_attack = ""
		start_attack(next)
	if attack_left <= 0.0 and reaction_left <= 0.0 and not anim_player.is_playing() and not light_pending and healing_left <= 0.0:
		anim_player.play("block" if guarding else "idle", 0.08)
	if not is_player and dash_left <= 0.0: think(delta)
	var direction := Vector3(move_axis.x, 0, move_axis.y)
	var committed_peril := not is_player and attack_left > 0.0 and not CombatRules.warning_type(attack_kind).is_empty()
	if committed_peril: direction = Vector3.ZERO
	if attack_left > 0.0: direction *= 0.2
	if attack_left > 0.0:
		if attack_kind == "retreat": direction = Vector3(move_axis.x, 0, move_axis.y) * 0.65
		elif attack_kind == "advancing" and not attack_done: direction += -visual.global_basis.z * 0.45
	if light_pending: direction *= 0.45
	if healing_left > 0.0: direction *= 0.2
	if reaction_left > 0.0 and attack_left <= 0.0: direction *= 0.3
	# Do not carry dash/lunge speed into ordinary movement after it expires.
	if forced_motion_last_frame and dash_left <= 0 and thrust_lunge_left <= 0:
		velocity.x = 0
		velocity.z = 0
	forced_motion_last_frame = dash_left > 0 or thrust_lunge_left > 0
	# Short acceleration/deceleration eases starts and directional changes.
	# Committed windups remain rooted and dash/thrust retain their exact speed.
	var acceleration := 38.0 if direction.length_squared() > 0.01 else 48.0
	velocity.x = move_toward(velocity.x, direction.x * MOVE_SPEED, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * MOVE_SPEED, acceleration * delta)
	if committed_peril:
		velocity.x = 0
		velocity.z = 0
	if thrust_lunge_left > 0:
		var active_time := minf(delta, thrust_lunge_left)
		var lunge_speed := CombatRules.THRUST_LUNGE_SPEED if is_player else 2.8
		if opponent != null:
			var offset := opponent.global_position - global_position
			offset.y = 0
			var ahead := offset.dot(attack_direction)
			var side_distance := (offset - attack_direction * ahead).length()
			var gap := 0.95 if opponent.ai_style != "colossus" else 1.2
			if ahead >= 0 and side_distance < gap: lunge_speed = minf(lunge_speed, maxf(0, ahead - gap) / maxf(delta, 0.00001))
		velocity.x = attack_direction.x * lunge_speed * active_time / maxf(delta, 0.00001)
		velocity.z = attack_direction.z * lunge_speed * active_time / maxf(delta, 0.00001)
		thrust_lunge_left = maxf(0, thrust_lunge_left - delta)
	if dash_left > 0.0:
		velocity.x = dash_direction.x * CombatRules.DASH_SPEED
		velocity.z = dash_direction.z * CombatRules.DASH_SPEED
		dash_left = maxf(0.0, dash_left - delta)
	if special_hit_left > 0:
		velocity.x = 0
		velocity.z = 0
	if knockback_left > 0.0:
		# Integrate the decaying impulse through normal collision-aware movement.
		# Movement input cannot overwrite it; walls still stop the body.
		var active_time := minf(delta, knockback_left)
		var strength := (knockback_left - active_time * 0.5) / CombatRules.THRUST_KNOCKBACK_DURATION
		var push := knockback_direction * CombatRules.THRUST_KNOCKBACK_SPEED * strength * active_time / maxf(delta, 0.00001)
		velocity.x = push.x
		velocity.z = push.z
		knockback_left = maxf(0.0, knockback_left - delta)
	velocity.y -= 20.0 * delta
	move_and_slide()
	if was_airborne and is_on_floor():
		if anim_player.current_animation == "jump": anim_player.play("idle", 0.08)
		CombatEffects.dash_dust(get_parent(), global_position)
		landed.emit()
	was_airborne = not is_on_floor()
	if anim_player.current_animation != "stagger_recover" and is_on_floor() and attack_left <= 0 and reaction_left <= 0 and special_hit_left <= 0 and healing_left <= 0 and dash_left <= 0 and not light_pending and deflect_left <= 0:
		var walking := Vector2(velocity.x, velocity.z).length() > 0.2
		var locomotion := ("guard_walk" if guarding else "walk") if walking else ("block" if guarding else "idle")
		if anim_player.current_animation != locomotion: anim_player.play(locomotion, 0.1)
	if opponent != null and opponent.hearts > 0 and not committed_peril and (not is_player or target_locked):
		var target := opponent.global_position - global_position
		target.y = 0
		if target.length() > 0.01:
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-target.x, -target.z), minf(1.0, delta * 12.0))
	if is_player and not target_locked and attack_left <= 0 and Vector2(velocity.x, velocity.z).length() > 0.2:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-12 * delta))
	if recovery_wait <= 0.0 and attack_left <= 0.0 and not light_pending and reaction_left <= 0.0 and healing_left <= 0.0:
		var recovery := CombatRules.recovery_per_second(hp / health_cap())
		posture = maxf(0.0, posture - recovery * (1.5 if guarding else 1.0) * delta)

func think(delta: float) -> void:
	EnemyBrain.step(self, delta)

func clear_actions() -> void:
	knockback_left = 0.0
	forced_motion_last_frame = false
	knockback_direction = Vector3.ZERO
	special_hit_left = 0
	thrust_lunge_left = 0
	thrust_lunge_started = false
	peril_windup_left = 0.0
	followup_left = 0.0
	followup_windup = false
	reversal_left = 0.0
	jump_buffer_left = 0.0
	coyote_left = 0.0
	if healing_left > 0.0: item_feedback.emit("HEAL INTERRUPTED")
	healing_left = 0.0
	if is_instance_valid(flask_model): flask_model.hide()
	attack_left = 0.0
	attack_impact_left = 0.0
	attack_done = true
	swing_sound_done = true
	light_pending = false
	light_held = false
	hold_time = 0.0
	queued_attack = ""
	queue_left = 0.0
	dash_left = 0.0
	mikiri_left = 0.0

func begin_light_input() -> void:
	if has_peril_armor(): return
	if healing_left > 0.0 or combat_locked or light_held or hearts <= 0 or stagger_left > 0.0 or reaction_left > 0.0 or dash_left > 0.0 or attack_left > 0.26: return
	light_held = true
	light_pending = true
	hold_time = 0.0
	end_guard()
	if attack_left <= 0.0: anim_player.play("charge", 0.04)

func release_light_input() -> void:
	light_held = false
	if not light_pending: return
	light_pending = false
	request_attack("light")

func cancel_light_input() -> void:
	light_held = false
	light_pending = false
	hold_time = 0.0
	if not combat_locked and attack_left <= 0.0 and stagger_left <= 0.0 and reaction_left <= 0.0 and healing_left <= 0.0:
		anim_player.play("idle", 0.08)

func request_attack(kind: String) -> void:
	if attack_left > 0.0 and attack_left <= 0.26:
		queued_attack = kind
		queue_left = 0.3
	else: start_attack(kind)

func select_light_attack() -> String:
	if not is_on_floor() and was_airborne: return "aerial"
	var movement := Vector3(move_axis.x, 0, move_axis.y)
	if movement.length() > 0.2:
		var forward := -visual.global_basis.z
		if absf(movement.normalized().dot(visual.global_basis.x)) > 0.55: return "spin"
		if movement.dot(forward) > 0.2: return "advancing"
		if movement.dot(forward) < -0.2: return "retreat"
	if combo_left <= 0.0: combo_step = 0
	var kind := "light" if combo_step % 2 == 0 else "light_reverse"
	combo_step += 1
	return kind

func start_attack(kind: String) -> void:
	if special_hit_left > 0: return
	if healing_left > 0.0 or combat_locked or hearts <= 0 or attack_left > 0.0 or stagger_left > 0.0 or dash_left > 0.0 or reaction_left > 0.0: return
	light_pending = false
	hold_time = 0.0
	if kind == "sprint": kind = "advancing"
	elif kind == "charged": kind = "thrust"
	end_guard()
	# AI already chooses its attack before the defensive/opening beat. Circling
	# must not silently turn a planned light into a much longer perilous spin.
	if kind == "light" and is_player: kind = select_light_attack()
	attack_kind = kind
	attack_serial += 1
	hit_serial = -1
	journal.record("attack", {"kind": kind, "serial": attack_serial})
	var profile := CombatRules.attack_profile(kind)
	var playback_rate := 0.55 if kind == "thrust" and not is_player else 1.0
	var warned := not is_player and not CombatRules.warning_type(kind).is_empty()
	peril_windup_left = CombatRules.peril_windup(kind) if warned else 0.0
	attack_impact_left = profile.startup / playback_rate + peril_windup_left
	attack_left = (profile.startup + profile.recovery) / playback_rate + peril_windup_left
	if warned and opponent != null:
		var facing := opponent.global_position - global_position
		if Vector2(facing.x, facing.z).length_squared() > 0.001: visual.rotation.y = atan2(-facing.x, -facing.z)
	attack_direction = (-visual.global_basis.z).normalized()
	if kind == "thrust":
		thrust_lunge_left = 0.0
		thrust_lunge_started = false
	attack_done = false
	peril_glint_done = false
	swing_sound_done = false
	combo_left = attack_left + 0.65
	recovery_wait = CombatRules.POSTURE_DELAY
	# Clear the equivalent full turn before blending out of a spin.
	var body: Node3D = visual.get_node("UpperBody")
	if anim_player.current_animation == "spin": anim_player.stop()
	body.rotation.y = wrapf(body.rotation.y, -PI, PI)
	var art := SkillCatalog.art_for_attack(kind)
	var clip := str(art.animation) if not art.is_empty() else kind
	if kind in ["bite", "peck"]: clip = "advancing" if kind == "bite" else "light"
	if warned: clip = "peril_" + kind
	# Keep telegraph animation aligned with the actual startup and recovery.
	var clip_duration := anim_player.get_animation(clip).length
	anim_player.play(clip, 0.035, 1.0 if kind == "art_flow" else clip_duration / attack_left)
	if warned: anim_player.advance(0.0)
	if kind in ["art_flow", "double_cut"]:
		followup_left = 0.49 if kind == "art_flow" else 0.48
		followup_windup = false
	attack_started.emit(self, kind)
	if not CombatRules.warning_type(kind).is_empty() and not is_player:
		CombatAudio.play("perilous_warning", 0.0, 0.85)

func play_swing_sound() -> void:
	if swing_sound_done or combat_locked: return
	swing_sound_done = true
	CombatAudio.play("thrust" if SkillCatalog.is_thrust(attack_kind) else "slash", 0.0, 0.9 if attack_kind in ["heavy", "art_descent"] else 1.0)

func start_dash(input_direction: Vector2 = Vector2.ZERO) -> bool:
	if special_hit_left > 0: return false
	if has_peril_armor(): return false
	if healing_left > 0.0 or combat_locked or hearts <= 0 or stagger_left > 0.0 or reaction_left > 0.0 or dash_cooldown > 0.0 or (attack_left > 0.0 and not attack_done): return false
	clear_actions()
	end_guard()
	directional_dash = input_direction.length() > 0.15
	dash_direction = Vector3(input_direction.x, 0, input_direction.y).normalized() if directional_dash else -visual.global_basis.z
	dash_direction.y = 0.0
	dash_direction = dash_direction.normalized()
	dash_left = CombatRules.DASH_DURATION
	dash_cooldown = CombatRules.DASH_COOLDOWN
	mikiri_left = 0.0 if directional_dash else CombatRules.MIKIRI_WINDOW
	anim_player.play("dash", 0.025)
	CombatEffects.dash_dust(get_parent(), global_position)
	CombatAudio.play("dash")
	return true

func begin_guard() -> void:
	if anim_player.current_animation == "stagger_recover" and anim_player.is_playing(): return
	if healing_left > 0.0 or combat_locked or attack_left > 0.0 or hearts <= 0 or guarding or stagger_left > 0.0 or dash_left > 0.0 or reaction_left > 0.0: return
	light_pending = false
	light_held = false
	guarding = true
	recovery_wait = minf(recovery_wait, 0.5)
	deflect_left = CombatRules.DEFLECT_WINDOW
	anim_player.play("deflect", 0.06)

func end_guard() -> void:
	if not combat_locked and guarding and attack_left <= 0.0 and reaction_left <= 0.0:
		anim_player.play("idle", 0.12)
	guarding = false

func resolve_attack() -> void:
	if combat_locked or opponent == null or opponent.hearts <= 0 or stagger_left > 0.0: return
	if opponent.combat_locked:
		if opponent.seal_protected and hit_serial != attack_serial and CombatGeometry.overlaps(self, opponent, CombatRules.attack_profile(attack_kind)):
			hit_serial = attack_serial
			struck.emit(opponent, "SEALED / TOUCH THE GOLD LANTERNS")
		return
	play_swing_sound()
	var profile := CombatRules.attack_profile(attack_kind)
	var facing := -visual.global_transform.basis.z
	CombatEffects.sword_sweep(get_parent(), global_position + Vector3.UP * float(profile.get("height", 1.5)) + facing * 1.25, attack_kind == "light_reverse", SkillCatalog.is_thrust(attack_kind))
	if hit_serial == attack_serial: return
	if not CombatGeometry.overlaps(self, opponent, profile): return
	hit_serial = attack_serial
	var damage := CombatRules.roll_damage(profile, rng)
	if buff_left > 0:
		damage.hp *= 1.25 if buff_id == "blood_oath_sugar" else 1.15
		damage.posture *= 1.25 if buff_id == "blood_oath_sugar" else 1.10
	journal.record("hit_attempt", {"kind": attack_kind, "damage": damage})
	var result := opponent.receive_attack(damage, attack_kind, self)
	struck.emit(opponent, result)
	if result == "DEFLECT":
		posture += damage.posture * rng.randf_range(1.2, 1.4)
		if posture >= max_posture: begin_stagger()
	elif result not in ["MIKIRI", "DODGE"]:
		focus = minf(100.0, focus + 4.0)

func has_peril_armor() -> bool:
	return not is_player and attack_left > 0.0 and not CombatRules.warning_type(attack_kind).is_empty()

func receive_attack(damage: Dictionary, kind: String = "light", attacker: Fighter = null) -> String:
	if combat_locked or hearts <= 0: return ""
	var thrust := SkillCatalog.is_thrust(kind)
	var unblockable := kind in ["sweep", "grab", "lightning"]
	journal.record("incoming", {"kind": kind, "damage": damage})
	if thrust and mikiri_left > 0.0 and attacker != null:
		var incoming := attacker.global_position - global_position
		incoming.y = 0.0
		if (-visual.global_basis.z).dot(incoming.normalized()) > 0.3:
			clear_actions()
			reaction_left = 0.55
			focus = minf(100.0, focus + 20.0)
			anim_player.play("mikiri", 0.025)
			attacker.clear_actions()
			attacker.guarding = false
			attacker.reaction_left = 0.75
			attacker.recovery_wait = CombatRules.POSTURE_DELAY
			attacker.posture = minf(attacker.max_posture, attacker.posture + 260.0)
			attacker.anim_player.play("hit", 0.03)
			if attacker.posture >= attacker.max_posture: attacker.begin_stagger()
			CombatEffects.burst(get_parent(), global_position + Vector3.UP * 0.45, "MIKIRI")
			CombatAudio.play("mikiri")
			return "MIKIRI"
	if dash_left > CombatRules.DASH_DURATION - 0.13 and (not thrust or directional_dash): return "DODGE"
	recovery_wait = 0.5 if guarding else CombatRules.POSTURE_DELAY
	var contact := global_position + Vector3.UP * 1.45
	if attacker != null: contact = (global_position + attacker.global_position) * 0.5 + Vector3.UP * 1.45
	contact += visual.global_basis.x * 0.65 + Vector3.UP * 0.35
	if guarding and deflect_left > 0.0 and not unblockable:
		reaction_left = 0.26
		anim_player.play("parry", 0.025)
		posture += damage.posture * rng.randf_range(0.1, 0.2)
		focus = minf(100.0, focus + 12.0)
		CombatEffects.burst(get_parent(), contact, "DEFLECT")
		CombatAudio.play("deflect")
		if posture >= max_posture: begin_stagger()
		if reversal_left > 0 and attacker != null and stagger_left <= 0:
			reversal_left = 0.0
			# Resolve the answer directly; it can itself be blocked or deflected.
			attacker.receive_attack({"hp": 45.0, "posture": 70.0}, "reversal_cut", self)
		return "DEFLECT"
	if guarding and not thrust and not unblockable:
		reaction_left = 0.26
		anim_player.play("block_hit", 0.025)
		posture += damage.posture * rng.randf_range(0.9, 1.1) * CombatRules.BLOCK_POSTURE_MULTIPLIER
		if not CombatRules.warning_type(kind).is_empty(): special_hit_left = CombatRules.SPECIAL_HIT_LOCK
		CombatEffects.burst(get_parent(), contact, "BLOCK")
		CombatAudio.play("block")
		if posture >= max_posture: begin_stagger()
		return "BLOCK"
	if damage.hp > 0:
		var blood_point := global_position + Vector3.UP * 1.35
		if attacker != null:
			var incoming := attacker.global_position - global_position
			incoming.y = 0
			blood_point += incoming.normalized() * 0.30
		CombatEffects.burst(get_parent(), blood_point, "HIT")
	CombatAudio.play("thrust_hit" if thrust else "hit")
	var previous_hp := hp
	hp = maxf(0.0, hp - damage.hp)
	if training_invulnerable: hp = maxf(1.0, hp)
	if previous_hp > hp: damage_received.emit(previous_hp - hp)
	# Thrust bonus applies only to a landed hit: deflect, Mikiri and dodge
	# returned above, so their existing counter/posture behavior is preserved.
	posture = minf(max_posture, posture + damage.posture * (CombatRules.THRUST_POSTURE_MULTIPLIER if thrust else 1.0))
	if hp <= 0.0:
		lose_heart()
	elif stagger_left > 0.0:
		return "HIT"
	elif posture >= max_posture:
		begin_stagger()
	elif has_peril_armor():
		# Damage still lands, but repeated slashes cannot flinch a committed
		# special out of its preparation, strike or recovery animation.
		journal.record("armored_hit", {"kind": attack_kind, "hp": hp, "posture": posture})
	else:
		clear_actions()
		guarding = false
		reaction_left = CombatRules.SWEEP_HIT_LOCK if kind == "sweep" else 0.3
		anim_player.play("hit", 0.035)
	if hp > 0 and stagger_left <= 0:
		if not CombatRules.warning_type(kind).is_empty():
			special_hit_left = CombatRules.SWEEP_HIT_LOCK if kind == "sweep" else CombatRules.SPECIAL_HIT_LOCK
		if thrust and (damage.hp > 0 or damage.posture > 0):
			knockback_direction = global_position - attacker.global_position if is_instance_valid(attacker) else visual.global_basis.z
			knockback_direction.y = 0
			if knockback_direction.length_squared() < 0.001: knockback_direction = visual.global_basis.z
			knockback_direction = knockback_direction.normalized()
			knockback_left = CombatRules.THRUST_KNOCKBACK_DURATION
	return "HIT"

func begin_stagger() -> void:
	if combat_locked or hearts <= 0 or stagger_left > 0.0: return
	clear_actions()
	posture = max_posture
	journal.record("posture_break", {"hp": hp, "hearts": hearts})
	stagger_left = STAGGER_DURATION if is_player else CombatRules.DEATHBLOW_WINDOW
	attack_left = 0.0
	attack_impact_left = 0.0
	attack_done = true
	guarding = false
	deflect_left = 0.0
	reaction_left = 0.0
	move_axis = Vector2.ZERO
	anim_player.play("stagger", 0.04)
	CombatAudio.play("stagger")
	staggered.emit(self)

func deathblow_available() -> bool:
	return not is_player and hearts > 0 and stagger_left > 0.0 and not combat_locked

func lose_heart() -> void:
	if combat_locked or hearts <= 0: return
	clear_actions()
	reaction_left = 0.0
	stagger_left = 0.0
	attack_done = true
	hearts -= 1
	lost_heart.emit(self)
	if hearts <= 0:
		move_axis = Vector2.ZERO
		if is_player: CombatAudio.play("player_death")
		eliminated.emit(self)
		return
	buff_id = ""
	buff_left = 0.0
	# Prototype round reset; per-heart carryover is an open balance decision.
	hp = health_cap()
	posture = 0.0
	attack_left = 0.0
	guarding = false
	deflect_left = 0.0
	anim_player.play("idle")

func build_motion_refinements(library: AnimationLibrary) -> void:
	# Lower-body choreography shares the attack's real impact timestamps.
	# This runs before the extended enemy windups are generated.
	for name_ in ["light", "light_reverse", "advancing", "retreat", "cross_cut", "rising_cut", "overhead_cut", "double_cut", "heavy", "thrust", "spin", "sweep", "grab", "art_whirlwind", "art_gale", "art_descent", "art_flow", "flow_return", "art_reversal"]:
		if not library.has_animation(name_): continue
		var clip := library.get_animation(name_)
		var kind: String = "light_reverse" if name_ == "flow_return" else name_
		var impact := minf(float(CombatRules.attack_profile(kind).startup), clip.length * 0.8)
		var reverse: bool = name_ in ["light_reverse", "flow_return", "retreat"]
		var low: bool = name_ in ["sweep", "art_whirlwind", "rising_cut"]
		for side in [-1.0, 1.0]:
			var label := "Left" if side < 0 else "Right"
			var leading: bool = (side < 0) != reverse
			var step := -0.27 if leading else 0.16
			if name_ in ["thrust", "art_gale"]: step *= 1.45
			if name_ == "art_reversal": step *= 0.4
			var base := Vector3(side * 0.2, 0.1, -0.09)
			var coil := base + Vector3(side * 0.035, 0, step * 0.35)
			var strike := base + Vector3(side * (0.11 if low else 0.05), 0, step)
			replace_pose_track(clip, label + "Boot:position", [[0, base], [impact * 0.65, coil], [impact, strike], [clip.length * 0.9, strike.lerp(base, 0.35)], [clip.length, base]])
		# More distinct whole-body skills: recoil, coil, extension, follow-through.
		if name_ == "art_gale":
			replace_pose_track(clip, "UpperBody:rotation", [[0, Vector3(0,-0.2,0)], [impact*0.72,Vector3(-0.08,-0.65,-0.08)], [impact,Vector3(0.25,0.25,0.04)], [clip.length,Vector3.ZERO]])
		elif name_ == "art_flow":
			replace_pose_track(clip, "UpperBody:rotation", [[0,Vector3.ZERO], [impact*0.7,Vector3(-0.08,-0.55,-0.06)], [impact,Vector3(0.12,0.55,0.07)], [0.46,Vector3(-0.06,0.38,0)], [clip.length,Vector3.ZERO]])
		elif name_ == "art_descent":
			replace_pose_track(clip, "UpperBody:rotation", [[0,Vector3.ZERO], [impact*0.7,Vector3(-0.22,-0.15,0)], [impact,Vector3(0.38,0.12,0)], [impact+0.08,Vector3(0.29,0.12,0)], [clip.length,Vector3.ZERO]])
	# Crouched push-off, low transit, braking step; no change to dash invulnerability.
	var dash := library.get_animation("dash")
	replace_pose_track(dash, "UpperBody:position", [[0,Vector3(0,0.95,0)], [0.04,Vector3(0,0.78,-0.06)], [0.14,Vector3(0,0.83,-0.1)], [dash.length,Vector3(0,1,0)]])
	replace_pose_track(dash, "UpperBody:rotation", [[0,Vector3(0.12,0,0)], [0.05,Vector3(0.32,-0.1,0)], [0.15,Vector3(0.22,0.06,0)], [dash.length,Vector3.ZERO]])
