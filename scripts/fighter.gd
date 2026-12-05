class_name Fighter
extends CharacterBody3D

signal damage_received(amount: float)
signal jumped
signal landed
signal item_feedback(message: String)
signal struck(victim: Fighter, result: String)
signal attack_started(fighter: Fighter, kind: String)
signal named_move_announced(label: String)
signal staggered(victim: Fighter)
signal lost_heart(victim: Fighter)
signal eliminated(victim: Fighter)

@export_enum("male", "female") var character_variant := "male"
@export_enum("original", "samurai") var base_character_model := "original"
var use_profile_character := true
var base_character: BaseCharacterVisual

var hp := CombatRules.MAX_HP
var posture := 0.0
var posture_reset_pending := false
var boss_recovery_left := 0.0
var boss_recovery_cooldown := 0.0
var boss_recovery_charges := CombatRules.BOSS_RECOVERY_CHARGES
var floor_variant := "" # Empty is the existing Father face-first fall.
var head_stomp_left := 0.0
var head_stomp_armed := false
var counter_escape_left := 0.0
var counter_escape_direction := Vector3.ZERO
var stomp_pose_left := 0.0
var counter_approach_left := 0.0
var hearts := CombatRules.STARTING_HEARTS
var guarding := false
var deflect_left := 0.0
var recovery_wait := 0.0
var combat_quiet_time := 0.0
var enemy_ai: EnemyAIController
var initiative = preload("res://scripts/ai/combat_initiative.gd").new()
var weapon_controller: BossWeaponController
var arsenal: PlayerArsenal
var art_preparing := false
var prone_left := 0.0
var prone_waiting := false
var roll_recovery_left := 0.0
var roll_clock_manual := false
var roll_previous_clock := AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
var roll_elapsed := 0.0
var roll_direction := Vector3.ZERO
var roll_start_heading := 0.0
var roll_body_heading := 0.0
var facing_lock_left := 0.0
var weapon_strike_profile := {}
var attack_left := 0.0
var attack_impact_left := 0.0
var attack_done := true
var boss_strike_profile := {}
var oath_contact_serial := -1
var swing_sound_done := true
var attack_kind := "light"
var opponent: Fighter
var is_player := false
var combatant_state: CombatantState
var externally_simulated := false
var network_replica := false
var replicated_grounded := true

func presentation_grounded() -> bool:
	return replicated_grounded if network_replica else (is_on_floor() or not is_physics_processing())

# Offline keeps its existing persistent-session adapter. Private authorities
# inject independent temporary state before adding each human fighter to the tree.
func item_state() -> Variant:
	return combatant_state if combatant_state != null else GameSession.current()
var ai_clock := 0.0
var move_axis := Vector2.ZERO
var animation_builder: FighterAnimations
var move_sequence: BossMoveSequence
var ai_planned_move := ""
var scripted_effect_active := false
var phase_transition_left := 0.0
var oath_phase_pending := 0
var oath_hovering := false
var lightning: LightningState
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
var knockback_speed := 0.0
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
	initiative.actor = self
	move_sequence = BossMoveSequence.new()
	move_sequence.actor = self
	animation_builder = FighterAnimations.new()
	animation_builder.actor = self
	scale = Vector3.ONE * 1.15
	rng.randomize()
	journal.record("seed", {"seed": rng.seed})
	build_model()
	arsenal = PlayerArsenal.new()
	arsenal.setup(self)
	arsenal.install_recovery_animations()
	lightning = LightningState.new(); lightning.actor = self
	if is_player or ai_style=="oath": lightning.install()
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.9
	collider.position.y = 0.95
	collider.shape = shape
	add_child(collider)
	build_combat_volumes()
	if combatant_state == null and is_player and GameSession.current().mode in ["campaign", "single_player"]:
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

var mikiri_captor: Fighter

func captured_by_father() -> bool:
	if not is_instance_valid(mikiri_captor) or mikiri_captor.hearts <= 0 or mikiri_captor.combat_locked or mikiri_captor.stagger_left > 0 or mikiri_captor.reaction_left > 0: return false
	var ai := mikiri_captor.enemy_ai
	return ai != null and ai.read_counter != null and (ai.read_counter.state == "vault" or (mikiri_captor.attack_kind == "father_backstab" and mikiri_captor.attack_left > 0 and not mikiri_captor.attack_done))

func command(action: String, payload: Dictionary = {}) -> bool:
	return submit_command(command_sequence + 1, journal.tick, action, payload)

# Shared input boundary for the offline driver and future trusted host.
# Actor ownership and network clock conversion must be checked by the host.
func submit_command(sequence: int, simulation_tick: int, action: String, payload: Dictionary = {}) -> bool:
	if captured_by_father(): return false
	if sequence <= command_sequence or absi(simulation_tick - journal.tick) > 6: return false
	if action not in ["light_down", "light_up", "heavy", "guard_down", "guard_up", "dash", "jump", "art", "art_release", "art_cancel", "item"]: return false
	if action == "dash":
		var direction: Variant = payload.get("direction", Vector2.ZERO)
		if not direction is Vector2 or not direction.is_finite() or direction.length() > 1.01: return false
	if action in ["art","art_release"] and (not payload.get("slot") is int or payload.slot < 0 or payload.slot >= 3): return false
	if action == "item" and (not payload.get("id") is String or not item_state().item_slots.has(payload.id)): return false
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
		"art_release": return arsenal.release(int(payload.slot))
		"art_cancel":
			if art_preparing: arsenal.cancel()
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
	parent.add_child(m, true)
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
	if is_player and use_profile_character and base_character_model == "original": base_character_model = GameSession.current().base_character_choice
	visual.add_child(base_character)
	base_character.setup(self, character_variant)

func animation_track(animation: Animation, path: String, keys: Array) -> void:
	animation_builder.animation_track(animation, path, keys)

func build_animations() -> void:
	animation_builder.build_animations()

func replace_pose_track(clip: Animation, path: String, keys: Array) -> void:
	animation_builder.replace_pose_track(clip, path, keys)

func build_stagger_recovery(library: AnimationLibrary) -> void:
	animation_builder.build_stagger_recovery(library)

func build_art_animations(library: AnimationLibrary) -> void:
	animation_builder.build_art_animations(library)

func build_locomotion(library: AnimationLibrary) -> void:
	animation_builder.build_locomotion(library)

func build_peril_windups(library: AnimationLibrary) -> void:
	animation_builder.build_peril_windups(library)

func restore_standing_pose() -> void:
	# Stop the outgoing root-motion tracks before restoring transforms. Blending
	# from the corpse clip otherwise reapplies its last 90-degree root rotation.
	anim_player.stop()
	visual.position = Vector3.ZERO
	visual.rotation.x = 0.0
	visual.rotation.z = 0.0
	visual.rotation_order = EULER_ORDER_YXZ
	visual.get_node("UpperBody").rotation = Vector3.ZERO
	anim_player.play("idle", 0.0)
	anim_player.advance(0.0)
	if is_instance_valid(base_character): base_character.pose_driver.reset_blend()

func build_special_animations(library: AnimationLibrary) -> void:
	animation_builder.build_special_animations(library)

func build_attack_variations(library: AnimationLibrary) -> void:
	animation_builder.build_attack_variations(library)

func build_utility_animations(library: AnimationLibrary) -> void:
	animation_builder.build_utility_animations(library)

func request_jump() -> bool:
	if boss_recovery_left > 0: return false
	if captured_by_father(): return false
	if art_preparing: return false
	if try_head_stomp(): return true
	var reading_sweep := is_instance_valid(opponent) and opponent.attack_left > 0 and CombatRules.warning_type(opponent.attack_kind) == "SWEEP"
	if not is_on_floor() or jump_buffer_left > 0 or reading_sweep: jump_counter_buffer = CombatRules.JUMP_COUNTER_BUFFER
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
	if item_state().available_item(id) <= 0:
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
	var error: Error = item_state().activate_item(pending_item)
	if error == OK:
		item_cooldown = SkillCatalog.ITEM_COOLDOWN
		match pending_item:
			"vitality_flask": hp = minf(health_cap(), hp + rng.randi_range(180, 220))
			"steadfast_charm": posture = maxf(0.0, posture - rng.randi_range(120, 160))
			"crimson_sugar", "blood_oath_sugar":
				buff_id = pending_item
				buff_left = 10.0 if buff_id == "blood_oath_sugar" else SkillCatalog.BUFF_DURATION
				hp = minf(hp, health_cap())
		journal.record("item_confirm", {"item": pending_item, "sequence": item_state().confirmed_sequence})
		item_feedback.emit(str(SkillCatalog.ITEMS[pending_item].short) + " ACTIVATED")
	else:
		item_feedback.emit("NO STOCK" if error == ERR_UNAVAILABLE else "SAVE FAILED - ITEM CANCELLED")
	anim_player.play("idle", 0.1)

func use_art(slot: int) -> bool:
	var slots: Array = item_state().art_slots
	if slot < 0 or slot >= slots.size(): return false
	return activate_art(str(slots[slot]))

func activate_art(id: String) -> bool:
	if not SkillCatalog.ARTS.has(id) or not journal.can_act(self): return false
	if combatant_state != null:
		if not combatant_state.allows_art(id): return false
	else:
		var session := GameSession.current()
		if not session.art_slots.has(id): return false
		if session.mode not in ["test", "tutorial", "sandbox"] and not PlayerProgress.current().data.owned_arts.has(id): return false
	var art: Dictionary = SkillCatalog.ARTS[id]
	if focus < float(art.focus) or float(art_cooldowns.get(id, 0)) > 0:
		item_feedback.emit("ART NOT READY / BUILD FOCUS BY DEFLECTING")
		return false
	focus -= float(art.focus)
	art_cooldowns[id] = float(art.cooldown)
	journal.record("art", {"id": id, "focus": focus})
	if id in ["one_mind","mortal_draw"] or art.has("weapon"):
		arsenal.begin(id)
	elif id == "ash_reversal":
		cancel_light_input()
		begin_guard()
		anim_player.play("art_reversal", 0.08)
		deflect_left = 0.45
		reversal_left = 0.45
	else: start_attack(str(art.attack))
	return true

func try_jump_counter() -> bool:
	if opponent == null or not journal.can_act(self) or is_on_floor(): return false
	if CombatRules.warning_type(opponent.attack_kind) != "SWEEP" or opponent.attack_left <= 0 or jump_counter_serial == opponent.attack_serial: return false
	var offset := global_position - opponent.global_position
	if Vector2(offset.x, offset.z).length() > CombatRules.JUMP_COUNTER_REACH or offset.y < 0.08 or offset.y > 3.0: return false
	jump_counter_serial = opponent.attack_serial
	jump_counter_buffer = 0.0
	head_stomp_armed = true
	head_stomp_left = CombatRules.HEAD_STOMP_WINDOW
	# First jump is evasion only: no damage, stun, focus, magnet movement,
	# extra bounce or interruption of the enemy's committed sweep.
	item_feedback.emit("SWEEP EVADED")
	journal.record("jump_counter", {"attack": jump_counter_serial})
	return true

func try_head_stomp() -> bool:
	if not head_stomp_armed or head_stomp_left <= 0 or not journal.can_act(self) or is_on_floor() or not is_instance_valid(opponent) or opponent.hearts <= 0 or opponent.combat_locked or opponent.phase_transition_left > 0: return false
	var offset := global_position-opponent.global_position
	var head_height := opponent.hurt_volume.position.y
	if Vector2(offset.x,offset.z).length() > CombatRules.HEAD_STOMP_REACH or offset.y < maxf(.85,head_height) or offset.y > head_height+2.2: return false
	head_stomp_armed = false; head_stomp_left = 0; jump_counter_buffer = 0; jump_buffer_left = 0
	counter_approach_left = 0
	# Only the deliberate second jump rewards the counter. Same 90 posture
	# as the existing head stomp; the former first-jump 160 is removed.
	focus = minf(100.0,focus+15.0)
	opponent.clear_actions()
	opponent.guarding = false
	opponent.reaction_left = .55
	opponent.anim_player.play("hit",.025)
	opponent.posture = minf(opponent.max_posture,opponent.posture+CombatRules.HEAD_STOMP_POSTURE)
	opponent.recovery_wait = CombatRules.POSTURE_DELAY
	if opponent.posture >= opponent.max_posture:
		opponent.posture_reset_pending = true
		opponent.begin_stagger()
	var stick := Vector3(move_axis.x,0,move_axis.y)
	counter_escape_direction = stick.normalized() if stick.length() > .15 else Vector3.ZERO
	counter_escape_left = .35
	velocity.y = JUMP_SPEED*CombatRules.HEAD_STOMP_BOUNCE
	velocity.x = counter_escape_direction.x*CombatRules.HEAD_STOMP_ESCAPE_SPEED
	velocity.z = counter_escape_direction.z*CombatRules.HEAD_STOMP_ESCAPE_SPEED
	anim_player.play("jump",.025)
	stomp_pose_left = .35
	CombatContactPool.emit_contact(get_parent(),opponent.global_position+Vector3.UP*(head_height+.65),"STOMP")
	item_feedback.emit("HEAD STOMP")
	journal.record("head_stomp",{"direction":counter_escape_direction,"posture":CombatRules.HEAD_STOMP_POSTURE})
	return true

func build_deathblow_animations(library: AnimationLibrary) -> void:
	animation_builder.build_deathblow_animations(library)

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
	# Floor recovery is advanced by simulation, never by the generic visual
	# clip-finished idle reset (render and physics clocks can differ).
	if prone_waiting or prone_left>0 or roll_recovery_left>0: return
	if clip.trim_prefix("named_") in ["spin", "peril_spin", "art_whirlwind"]: visual.get_node("UpperBody").rotation.y = 0.0
	if not combat_locked and hearts > 0 and attack_left <= 0.0 and stagger_left <= 0.0 and not light_pending and healing_left <= 0.0:
		anim_player.play("block" if guarding else "idle", 0.08)

func reset_for_practice() -> void:
	if lightning!=null: lightning.reset()
	oath_phase_pending = 0
	initiative = preload("res://scripts/ai/combat_initiative.gd").new()
	initiative.actor = self
	boss_recovery_cooldown = 0
	boss_recovery_charges = CombatRules.BOSS_RECOVERY_CHARGES
	posture_reset_pending = false
	if move_sequence != null: move_sequence.reset()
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
	for key in ["deflect_bag", "attack_bag", "attack_bag_key"]:
		if has_meta(key): remove_meta(key)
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
	combat_quiet_time = 0.0
	enemy_ai = null
	if weapon_controller != null: weapon_controller.cancel()
	ai_clock = 0.7
	guarding = false
	deflect_left = 0.0
	velocity = Vector3.ZERO
	move_axis = Vector2.ZERO
	if anim_player != null: restore_standing_pose()

func _physics_process(delta: float) -> void:
	if externally_simulated: return
	simulate_step(delta)

# One owner advances combat. The offline driver and authority share this path.
func simulate_step(delta: float) -> void:
	journal.step(self, delta)
	boss_recovery_cooldown = maxf(0,boss_recovery_cooldown-delta)
	if boss_recovery_left > 0 and not combat_locked and hearts > 0:
		step_boss_posture_recovery(delta)
		return
	stomp_pose_left = maxf(0,stomp_pose_left-delta)
	head_stomp_left = maxf(0,head_stomp_left-delta)
	if head_stomp_left <= 0: head_stomp_armed = false
	if posture >= max_posture and protected_posture_sequence(): posture_reset_pending = true
	if posture_reset_pending and not combat_locked and hearts > 0 and not protected_posture_sequence() and attack_left <= 0 and reaction_left <= 0 and stagger_left <= 0:
		finish_posture_recovery()
	facing_lock_left = maxf(0,facing_lock_left-delta)
	if weapon_controller != null: weapon_controller.step(delta)
	if arsenal != null: arsenal.step(delta)
	if enemy_ai != null:
		if phase_transition_left > 0: enemy_ai.transition(EnemyAIController.State.PHASE_TRANSITION,true)
		elif stagger_left > 0: enemy_ai.transition(EnemyAIController.State.POSTURE_BROKEN,true)
	if combat_locked or hearts <= 0:
		if lightning!=null: lightning.reset()
		return
	if ai_style=="oath" and oath_phase_pending>0:
		var stage := oath_phase_pending
		oath_phase_pending = 0
		clear_actions()
		phase_transition_left = 1.75
		preload("res://scripts/oath_equipment.gd").ensure(self).start_transition(stage==3)
		journal.record("boss_phase",{"phase":stage,"weapon_pool":BossMovesets.phase(self)})
		named_move_announced.emit("STORM OATH" if stage==3 else "CROSSED STANDARD")
	if lightning!=null and lightning.step(delta): return
	if captured_by_father():
		move_axis = Vector2.ZERO
		velocity.x = 0; velocity.z = 0
		velocity.y -= 20 * delta
		move_and_slide()
		return
	if prone_left > 0 or prone_waiting or roll_recovery_left > 0:
		step_floor_recovery(delta)
		return
	if enemy_ai != null and enemy_ai.read_counter != null and enemy_ai.read_counter.advance_forced(delta): return
	if attack_left > 0.0 or light_pending or art_preparing:
		combat_quiet_time = 0.0
	else:
		combat_quiet_time += delta
	if phase_transition_left > 0:
		phase_transition_left = maxf(0, phase_transition_left - delta)
		if has_node("OathEquipment"): get_node("OathEquipment").step_transition()
		velocity.x = 0
		velocity.z = 0
		velocity.y -= 20 * delta
		move_and_slide()
		if phase_transition_left <= 0: anim_player.play("idle", 0.15)
		return
	# Posture can also arrive from counters, effects or restored state. Crossing
	# its cap creates a stagger opportunity; it never spends a heart by itself.
	if hp > 0 and posture >= max_posture and stagger_left <= 0 and not protected_posture_sequence() and not posture_reset_pending:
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
			if posture_reset_pending: finish_posture_recovery()
			else: posture = 0.0 if is_player and combatant_state == null else max_posture * 0.75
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
		CombatEffects.weapon_glint(presentation_weapon())
	if attack_left > 0 and attack_kind in ["thrust","art_spear_pierce"] and not thrust_lunge_started and attack_impact_left - delta <= 0.12:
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
	if attack_left <= 0.0 and posture >= max_posture and stagger_left <= 0 and hp > 0:
		if posture_reset_pending:
			if not protected_posture_sequence() and reaction_left <= 0: finish_posture_recovery()
		else:
			begin_stagger()
			return
	if attack_left <= 0.0 and queued_attack != "" and reaction_left <= 0.0:
		var next := queued_attack
		queued_attack = ""
		start_attack(next)
	if attack_left <= 0.0 and reaction_left <= 0.0 and not anim_player.is_playing() and not light_pending and healing_left <= 0.0:
		anim_player.play("block" if guarding else "idle", 0.08)
	if not is_player and dash_left <= 0.0: think(delta)
	if enemy_ai!=null and enemy_ai.pressure_director!=null and BossPressureDirector.applies(self) and reaction_left<=0 and stagger_left<=0 and dash_left<=0:
		enemy_ai.pressure_director.step_motion(delta)
	if boss_recovery_left > 0:
		step_boss_posture_recovery(delta)
		return
	var direction := Vector3(move_axis.x, 0, move_axis.y)
	if art_preparing: direction *= PlayerArsenal.ONE_MIND_MOVE_MULTIPLIER
	var committed_peril := not is_player and attack_left > 0.0 and not CombatRules.warning_type(attack_kind).is_empty()
	if committed_peril: direction = Vector3.ZERO
	if attack_left > 0.0: direction *= 0.2
	if attack_left > 0.0:
		if attack_kind == "retreat": direction = Vector3(move_axis.x, 0, move_axis.y) * 0.65
		elif attack_kind == "advancing" and not attack_done and (weapon_controller == null or not weapon_controller.owns_contact()) and not (ai_style=="father" and enemy_ai!=null and enemy_ai.pressure_director!=null): direction += -visual.global_basis.z * 0.45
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
		if attack_kind == "art_spear_pierce": lunge_speed *= CombatRules.SPEAR_PIERCE_LUNGE_MULTIPLIER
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
		var push := knockback_direction * knockback_speed * strength * active_time / maxf(delta, 0.00001)
		velocity.x = push.x
		velocity.z = push.z
		knockback_left = maxf(0.0, knockback_left - delta)
	if counter_approach_left > 0 and is_instance_valid(opponent):
		var towards := opponent.global_position-global_position
		towards.y = 0
		var speed := minf(CombatRules.COUNTER_APPROACH_SPEED,maxf(0,towards.length()-.90)/maxf(delta,.00001))
		var approach := towards.normalized()*speed
		velocity.x = approach.x; velocity.z = approach.z
		counter_approach_left = maxf(0,counter_approach_left-delta)
	if counter_escape_left > 0:
		velocity.x = counter_escape_direction.x*CombatRules.HEAD_STOMP_ESCAPE_SPEED
		velocity.z = counter_escape_direction.z*CombatRules.HEAD_STOMP_ESCAPE_SPEED
		counter_escape_left = maxf(0,counter_escape_left-delta)
	if oath_hovering: velocity.y = 0
	else: velocity.y -= 20.0 * delta
	move_and_slide()
	if lightning!=null and lightning.charged and is_on_floor():
		lightning.fail_landing()
		was_airborne = false
		landed.emit()
		return
	if was_airborne and is_on_floor():
		head_stomp_armed = false; head_stomp_left = 0; counter_escape_left = 0; counter_approach_left = 0
		if anim_player.current_animation == "jump": anim_player.play("idle", 0.08)
		CombatEffects.dash_dust(get_parent(), global_position)
		landed.emit()
	was_airborne = not is_on_floor()
	if anim_player.current_animation != "stagger_recover" and is_on_floor() and attack_left <= 0 and reaction_left <= 0 and special_hit_left <= 0 and healing_left <= 0 and dash_left <= 0 and not light_pending and not art_preparing and deflect_left <= 0 and not lightning.charged:
		var walking := Vector2(velocity.x, velocity.z).length() > 0.2
		var locomotion := ("guard_walk" if guarding else "walk") if walking else ("block" if guarding else "idle")
		if anim_player.current_animation != locomotion: anim_player.play(locomotion, 0.1)
	var named_committed := move_sequence != null and move_sequence.active_id != "" and attack_left > 0 and attack_impact_left <= 0.12
	if weapon_controller != null and weapon_controller.owns_contact() and attack_impact_left <= .12: named_committed = true
	if ai_style == "oath" and move_sequence.active_id != "" and scripted_effect_active: named_committed = true
	var committed_art := art_preparing or (attack_kind in ["art_one_mind","art_one_mind_finish"] and attack_left > 0)
	if opponent != null and opponent.hearts > 0 and not named_committed and not committed_peril and not committed_art and facing_lock_left <= 0 and reaction_left <= 0 and (not is_player or target_locked):
		var target := opponent.global_position - global_position
		target.y = 0
		if target.length() > 0.01:
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-target.x, -target.z), minf(1.0, delta * 12.0))
	if is_player and not target_locked and facing_lock_left <= 0 and not art_preparing and attack_left <= 0 and Vector2(velocity.x, velocity.z).length() > 0.2:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-12 * delta))
	if recovery_wait <= 0.0 and attack_left <= 0.0 and not light_pending and reaction_left <= 0.0 and healing_left <= 0.0:
		var recovery := CombatRules.recovery_per_second(hp / health_cap())
		recovery *= BossPressureDirector.recovery_multiplier(self)
		var multiplier := 1.5 if guarding else 1.0
		if is_player: multiplier = 1.0
		if is_player and guarding and combat_quiet_time >= CombatRules.GUARDED_RECOVERY_DELAY:
			multiplier = CombatRules.GUARDED_RECOVERY_MULTIPLIER
		posture = maxf(0.0, posture - recovery * multiplier * delta)

func try_boss_posture_recovery() -> bool:
	if is_player or not has_meta("boss_model_role") or ai_style == "training" or not is_instance_valid(opponent) or opponent.hearts <= 0: return false
	if boss_recovery_charges <= 0 or boss_recovery_cooldown > 0 or posture < max_posture*CombatRules.BOSS_RECOVERY_THRESHOLD or posture >= max_posture or posture_reset_pending: return false
	if not journal.can_act(self): return false
	if move_sequence != null and move_sequence.active_id != "": return false
	if weapon_controller != null and weapon_controller.busy(): return false
	if enemy_ai != null and enemy_ai.read_counter != null and enemy_ai.read_counter.state != "idle": return false
	clear_actions(); end_guard()
	boss_recovery_charges -= 1
	boss_recovery_cooldown = CombatRules.BOSS_RECOVERY_COOLDOWN
	boss_recovery_left = CombatRules.BOSS_RECOVERY_DURATION
	move_axis = Vector2.ZERO; velocity.x = 0; velocity.z = 0
	var brace := ai_style in ["colossus","demon","hound","rooster","dragon","twins"]
	anim_player.play("arsenal/boss_posture_brace" if brace else "arsenal/boss_posture_channel",.10)
	item_feedback.emit("POSTURE RECOVERY")
	journal.record("boss_posture_recovery_begin",{"charges":boss_recovery_charges,"fraction":CombatRules.BOSS_RECOVERY_FRACTION})
	return true

func step_boss_posture_recovery(delta: float) -> void:
	move_axis = Vector2.ZERO; velocity.x = 0; velocity.z = 0
	velocity.y -= 20*delta; move_and_slide()
	boss_recovery_left = maxf(0,boss_recovery_left-delta)
	if boss_recovery_left <= 0:
		var previous := posture
		posture = maxf(0,posture-max_posture*CombatRules.BOSS_RECOVERY_FRACTION)
		recovery_wait = CombatRules.POSTURE_DELAY
		anim_player.play("idle",.12)
		journal.record("boss_posture_recovery_complete",{"recovered":previous-posture})

func think(delta: float) -> void:
	if bool(get_meta("guided_training",false)):
		if move_sequence != null: move_sequence.step(delta)
		move_axis = Vector2.ZERO
		return
	if try_boss_posture_recovery(): return
	if GamePreferences.current().data.get("advanced_enemy_ai", true):
		if enemy_ai == null:
			enemy_ai = EnemyAIController.new()
			enemy_ai.setup(self)
		if weapon_controller == null and GamePreferences.current().data.get("expanded_boss_weapons",true) and ai_style in ["colossus","storm","guardian","warden","sentinel","hunter"]:
			weapon_controller = BossWeaponController.new()
			weapon_controller.setup(self)
		enemy_ai.tick(delta)
		return
	EnemyBrain.step(self, delta)

func clear_actions() -> void:
	restore_roll_clock()
	oath_hovering = false
	initiative.committed_serial = -1
	initiative.committed_generation = -1
	initiative.reserved = false
	boss_recovery_left = 0
	floor_variant = ""
	mikiri_captor = null
	if is_instance_valid(visual):
		for cue in visual.get_children():
			if str(cue.name).begins_with("SweepWindupArc"): cue.queue_free()
	head_stomp_armed = false; head_stomp_left = 0; counter_escape_left = 0; stomp_pose_left = 0; counter_approach_left = 0
	if weapon_controller != null: weapon_controller.cancel()
	if arsenal != null: arsenal.cancel()
	prone_left = 0
	prone_waiting = false; roll_recovery_left = 0; roll_elapsed = 0
	facing_lock_left = 0
	if is_instance_valid(visual):
		visual.rotation.x = 0
		visual.rotation.z = 0
		visual.rotation_order = EULER_ORDER_YXZ
		visual.position.y = 0
	phase_transition_left = 0.0
	if move_sequence != null: move_sequence.cancel()
	boss_strike_profile.clear()
	ai_planned_move = ""
	knockback_left = 0.0
	knockback_speed = 0.0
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
	if lightning!=null and lightning.try_return(): return
	if captured_by_father(): return
	if arsenal != null and arsenal.buffer_finish_input(): return
	if art_preparing: return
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
	if lightning!=null and lightning.try_return(): return
	if combat_locked or hearts<=0 or stagger_left>0 or reaction_left>0 or healing_left>0 or prone_waiting or roll_recovery_left>0: return
	if attack_left > 0.0 and attack_left <= 0.26:
		if queued_attack!="": return # One slot; repeated inputs cannot extend its lifetime.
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

func start_attack(kind: String, requested_startup := -1.0, choreography: Dictionary = {}) -> void:
	if lightning!=null and lightning.try_return(): return
	if boss_recovery_left > 0: return
	if captured_by_father(): return
	if art_preparing or prone_left > 0 or prone_waiting or roll_recovery_left > 0: return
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
	combat_quiet_time = 0.0
	weapon_strike_profile.clear()
	boss_strike_profile.clear()
	var oath_scripted := ai_style == "oath" and not choreography.is_empty() and move_sequence != null and move_sequence.active_id != ""
	if oath_scripted:
		boss_strike_profile = {"scripted":true}
		if choreography.get("weapon", "sword") == "polearm":
			boss_strike_profile.merge({"reach":4.1,"width":3.4,"height":1.6,"thickness":1.0})
		if choreography.get("pose", "") == "overhead": boss_strike_profile.width = 1.1
		if choreography.get("pose", "") in ["draw","reverse"]:
			boss_strike_profile.merge({"reach":2.4,"height":1.8,"thickness":1.0},true)
		if choreography.get("pose", "") == "palm": boss_strike_profile.merge({"reach":1.0,"width":.8,"height":1.7,"thickness":.6},true)
		if kind == "thrust":
			boss_strike_profile.merge({"width":.65,"thickness":.65,"height":1.6},true)
			if choreography.get("weapon","sword") == "sword": boss_strike_profile.reach = 2.65
		if kind == "sweep": boss_strike_profile.merge({"reach":2.15,"width":4.1,"height":.45,"thickness":.35},true)
	attack_serial += 1
	hit_serial = -1
	journal.record("attack", {"kind": kind, "serial": attack_serial})
	var profile := CombatRules.attack_profile(kind)
	var playback_rate := 0.55 if kind == "thrust" and not is_player else 1.0
	var warned := not is_player and not CombatRules.warning_type(kind).is_empty()
	peril_windup_left = CombatRules.peril_windup(kind) if warned else 0.0
	attack_impact_left = profile.startup / playback_rate + peril_windup_left
	attack_left = (profile.startup + profile.recovery) / playback_rate + peril_windup_left
	var original_startup := attack_impact_left
	if requested_startup > attack_impact_left:
		attack_left += requested_startup - attack_impact_left
		attack_impact_left = requested_startup
	if oath_scripted:
		attack_impact_left = float(choreography.startup)
		attack_left = attack_impact_left + float(choreography.recovery)
		peril_windup_left = 0
	if choreography.get("weapon_attack",false):
		weapon_strike_profile = choreography.profile.duplicate()
		attack_impact_left = float(choreography.startup)
		attack_left = attack_impact_left + float(choreography.recovery)
		peril_windup_left = 0
	if warned and opponent != null:
		var facing := opponent.global_position - global_position
		if Vector2(facing.x, facing.z).length_squared() > 0.001: visual.rotation.y = atan2(-facing.x, -facing.z)
	attack_direction = (-visual.global_basis.z).normalized()
	if kind in ["thrust","art_spear_pierce"]:
		thrust_lunge_left = 0.0
		thrust_lunge_started = false
		if oath_scripted: thrust_lunge_started = true
		if kind == "thrust" and choreography.get("weapon_attack",false): thrust_lunge_started = true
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
	if requested_startup > original_startup:
		clip = animation_builder.retime_startup(clip, original_startup, attack_impact_left, attack_left)
	if oath_scripted: clip = str(choreography.clip)
	if choreography.get("weapon_attack",false): clip = str(choreography.clip)
	# Keep telegraph animation aligned with the actual startup and recovery.
	var clip_duration := anim_player.get_animation(clip).length
	if BossPressureDirector.applies(self):
		set_meta("reference_startup",attack_impact_left)
		set_meta("reference_duration",attack_left)
	anim_player.play(clip, 0.035, 1.0 if kind == "art_flow" else clip_duration / attack_left)
	if warned: anim_player.advance(0.0)
	if kind in ["art_flow", "double_cut"]:
		followup_left = 0.49 if kind == "art_flow" else 0.48
		followup_windup = false
	if oath_scripted: followup_left = 0
	if choreography.get("weapon_attack",false): followup_left = 0
	attack_started.emit(self, kind)
	if not is_player and initiative.hit_streak>=2 and initiative.resists_basic("light"):
		CombatEffects.weapon_glint(presentation_weapon())
	if not is_player and initiative.reserved:
		if journal.elapsed<initiative.counter_until:
			initiative.commit()
			CombatEffects.weapon_glint(presentation_weapon())
		else: initiative.reserved = false
	if not CombatRules.warning_type(kind).is_empty() and not is_player:
		CombatAudio.play("perilous_warning", 0.0, 0.85)
		if CombatRules.warning_type(kind) == "SWEEP": CombatEffects.sweep_cue(visual,float(active_attack_profile().reach),attack_impact_left)

func play_swing_sound() -> void:
	if swing_sound_done or combat_locked: return
	swing_sound_done = true
	if weapon_controller != null and weapon_controller.owns_contact():
		CombatAudio.play("thrust" if weapon_controller.mode in ["bow","spear"] else "slash",-2,.65 if weapon_controller.mode == "hammer" else 1.1)
		return
	CombatAudio.play("thrust" if SkillCatalog.is_thrust(attack_kind) else "slash", 0.0, 0.9 if attack_kind in ["heavy", "art_descent"] else 1.0)

func start_dash(input_direction: Vector2 = Vector2.ZERO) -> bool:
	if boss_recovery_left > 0: return false
	if captured_by_father(): return false
	if prone_waiting:
		if prone_left > 0 or input_direction.length() <= .15 or combat_locked or hearts <= 0: return false
		return start_floor_roll(input_direction)
	if roll_recovery_left > 0: return false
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

func start_floor_roll(input_direction: Vector2) -> bool:
	if input_direction.length() <= .15: return false
	var fallen_variant := floor_variant
	roll_start_heading = visual.rotation.y
	var desired := Vector3(input_direction.x,0,input_direction.y).normalized()
	var local_direction := desired.rotated(Vector3.UP,-roll_start_heading)
	var variant := "left" if local_direction.x < 0 else "right"
	if absf(local_direction.z) > absf(local_direction.x):
		variant = "forward" if local_direction.z < 0 else "backward"
	var side := -1.0 if variant in ["left","backward"] else 1.0
	# Turn across the chosen travel before the shoulder roll, then regain the
	# original combat facing while standing. Diagonals keep their exact input.
	roll_body_heading = atan2(-desired.x,-desired.z)+side*PI*.5
	clear_actions()
	floor_variant = fallen_variant
	prone_waiting = false; prone_left = 0
	stagger_left = 0; special_hit_left = 0
	roll_direction = desired
	roll_recovery_left = PlayerArsenal.ROLL_DURATION; roll_elapsed = 0
	reaction_left = roll_recovery_left
	visual.rotation_order = EULER_ORDER_YZX
	var starting := floor_euler()
	visual.rotation = Vector3(starting.x,roll_start_heading,starting.z)
	var roll_clip := "arsenal/prone_roll_"+variant if floor_variant.is_empty() else "arsenal/peril_roll_"+floor_variant+"_"+variant
	anim_player.play(roll_clip,.02)
	roll_previous_clock = anim_player.callback_mode_process
	roll_clock_manual = true
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim_player.advance(0)
	dash_cooldown = CombatRules.DASH_COOLDOWN
	journal.record("prone_roll_begin",{"direction":roll_direction,"variant":variant})
	return true

func restore_roll_clock() -> void:
	if roll_clock_manual and is_instance_valid(anim_player): anim_player.callback_mode_process = roll_previous_clock
	roll_clock_manual = false

func step_floor_recovery(delta: float) -> void:
	combat_quiet_time = 0
	move_axis = Vector2.ZERO
	velocity.x = 0; velocity.z = 0
	if not is_on_floor(): velocity.y -= 24.0*delta
	else: velocity.y = 0
	if roll_recovery_left > 0:
		roll_elapsed += delta
		roll_recovery_left = maxf(0,roll_recovery_left-delta)
		reaction_left = roll_recovery_left
		# One physics clock owns both recovery and the displayed clip. Render
		# cadence must not truncate the final stand-up frames.
		anim_player.seek(minf(roll_elapsed,PlayerArsenal.ROLL_DURATION),true)
		var align := smoothstep(0.0,.12,roll_elapsed)
		var return_facing := smoothstep(.60,PlayerArsenal.ROLL_DURATION,roll_elapsed)
		visual.rotation.y = lerp_angle(lerp_angle(roll_start_heading,roll_body_heading,align),roll_start_heading,return_facing)
		if roll_elapsed < .60:
			velocity.x = roll_direction.x*3.0; velocity.z = roll_direction.z*3.0
		move_and_slide()
		if roll_recovery_left <= 0:
			restore_roll_clock()
			if posture_reset_pending: finish_posture_recovery()
			visual.rotation.x = 0; visual.rotation.z = 0; visual.position.y = 0
			visual.rotation_order = EULER_ORDER_YXZ
			floor_variant = ""
			# The completed roll stores a full turn (2 PI). Blending that scalar
			# into idle would twist the newly upright character another half turn.
			anim_player.play("idle",0.0)
			anim_player.advance(0)
			base_character.pose_driver.reset_blend()
			journal.record("prone_roll_end",{})
		return
	prone_left = maxf(0,prone_left-delta)
	reaction_left = maxf(.1,prone_left)
	if knockback_left > 0:
		var active := minf(delta,knockback_left)
		var strength := (knockback_left-active*.5)/CombatRules.PERIL_KNOCKBACK_DURATION
		var push := knockback_direction*knockback_speed*strength*active/maxf(delta,.00001)
		velocity.x = push.x; velocity.z = push.z
		knockback_left = maxf(0,knockback_left-delta)
	move_and_slide()
	if prone_left <= 0 and anim_player.current_animation != floor_hold_clip(): anim_player.play(floor_hold_clip(),.04)

func floor_euler() -> Vector3:
	return {"back":Vector3(PI*.49,0,0),"left":Vector3(0,0,PI*.49),"right":Vector3(0,0,-PI*.49)}.get(floor_variant,Vector3(-PI*.49,0,0))

func floor_hold_clip() -> String:
	return "arsenal/prone_hold" if floor_variant.is_empty() else "arsenal/peril_hold_"+floor_variant

func begin_peril_knockdown(attacker: Fighter) -> void:
	var push := global_position-attacker.global_position
	push.y = 0
	if push.length_squared() < .001: push = attacker.attack_direction
	push = push.normalized()
	var relative := visual.global_basis.orthonormalized().inverse()*push
	clear_actions(); end_guard()
	floor_variant = ("right" if relative.x>0 else "left") if absf(relative.x)>absf(relative.z) else ("back" if relative.z>0 else "front")
	stagger_left = 0; special_hit_left = 0
	prone_waiting = true; prone_left = CombatRules.PERIL_FALL_DURATION; reaction_left = prone_left
	facing_lock_left = prone_left
	knockback_direction = push; knockback_left = CombatRules.PERIL_KNOCKBACK_DURATION; knockback_speed = CombatRules.PERIL_KNOCKBACK_SPEED
	if posture >= max_posture: posture_reset_pending = true
	anim_player.play("arsenal/peril_fall_"+floor_variant,.025)
	journal.record("peril_knockdown",{"direction":push,"orientation":floor_variant})

func begin_guard() -> void:
	if boss_recovery_left > 0: return
	if captured_by_father(): return
	if art_preparing: return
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
	if combat_locked or phase_transition_left > 0 or opponent == null or opponent.hearts <= 0 or stagger_left > 0.0: return
	if opponent.combat_locked:
		if opponent.seal_protected and hit_serial != attack_serial and CombatGeometry.overlaps(self, opponent, CombatRules.attack_profile(attack_kind)):
			hit_serial = attack_serial
			struck.emit(opponent, "SEALED / TOUCH THE GOLD LANTERNS")
		return
	play_swing_sound()
	var weapon_contact := weapon_controller != null and weapon_controller.owns_contact() and attack_kind != "art_hammer_quake"
	if weapon_contact and weapon_controller.mode == "bow":
		if hit_serial != attack_serial:
			hit_serial = attack_serial
			weapon_controller.launch_arrow()
		return
	if not boss_strike_profile.is_empty():
		if oath_contact_serial == attack_serial: return
		oath_contact_serial = attack_serial
		journal.record("oath_contact", {"serial":attack_serial,"kind":attack_kind,"move":move_sequence.active_id})
	var profile := active_attack_profile()
	var facing := -visual.global_transform.basis.z
	if attack_kind == "art_hammer_quake":
		CombatEffects.ground_ring(get_parent(),global_position,3.5)
	elif attack_kind == "father_dragon_slash":
		CombatEffects.diagonal_downstroke(get_parent(),global_position+Vector3.UP*1.55+facing,visual.global_basis)
	elif attack_kind == "art_mortal_draw":
		CombatEffects.crimson_draw(get_parent(),global_position+Vector3.UP*1.5+facing*1.1,visual.global_basis,arsenal.pulse>0 if arsenal != null else false)
	elif attack_kind == "art_one_mind":
		if arsenal != null and arsenal.elapsed < PlayerArsenal.ONE_MIND_BURST_START:
			CombatEffects.rising_draw(get_parent(),global_position+Vector3.UP*1.5+facing*1.2,visual.global_basis)
		else: CombatEffects.flurry_cut(get_parent(),global_position+Vector3.UP*1.4+facing*1.8,arsenal.pulse if arsenal != null else 0,visual.global_basis.orthonormalized())
	elif not is_player and CombatRules.warning_type(attack_kind) == "SWEEP":
		CombatEffects.sweep_cue(visual,float(profile.reach),.18,true)
	elif BossPressureDirector.applies(self) and not weapon_contact and attack_kind in ["light","light_reverse","cross_cut","rising_cut","double_cut","overhead_cut","heavy","advancing","retreat"]:
		CombatEffects.reference_boss_cut(self)
	elif boss_strike_profile.is_empty() and not weapon_contact:
		CombatEffects.sword_sweep(get_parent(), global_position + Vector3.UP * float(profile.get("height", 1.5)) + facing * 1.25, attack_kind == "light_reverse", SkillCatalog.is_thrust(attack_kind))
	if hit_serial == attack_serial: return
	if not is_player and CombatRules.warning_type(attack_kind) == "SWEEP":
		if not CombatGeometry.overlaps(self,opponent,profile): return
	elif weapon_contact:
		if not weapon_controller.overlap(opponent): return
	elif not CombatGeometry.overlaps(self, opponent, profile): return
	hit_serial = attack_serial
	var damage := CombatRules.roll_damage(profile, rng, attack_kind, not is_player)
	if buff_left > 0:
		damage.hp *= 1.25 if buff_id == "blood_oath_sugar" else 1.15
		damage.posture *= 1.25 if buff_id == "blood_oath_sugar" else 1.10
	journal.record("hit_attempt", {"kind": attack_kind, "damage": damage})
	var result := opponent.receive_attack(damage, attack_kind, self)
	if result == "HIT" and attack_kind == "father_backstab" and opponent.hearts > 0:
		opponent.clear_actions()
		opponent.prone_left = PlayerArsenal.FALL_DURATION
		opponent.prone_waiting = true
		opponent.reaction_left = PlayerArsenal.FALL_DURATION
		opponent.anim_player.play("arsenal/prone",.025)
		opponent.journal.record("backstab_prone",{})
		if enemy_ai != null and enemy_ai.read_counter != null: enemy_ai.read_counter.on_backstab_hit()
	struck.emit(opponent, result)
	apply_strike_result(damage,result)

func apply_strike_result(damage: Dictionary, result: String) -> void:
	if result == "DEFLECT":
		if not is_player: initiative.yielded()
		set_meta("last_deflected_at", journal.elapsed)
		if bool(damage.get("no_deflect_posture",false)): return
		posture += damage.posture * rng.randf_range(1.2, 1.4)
		if posture >= max_posture and not has_peril_armor(): begin_stagger()
	elif result not in ["MIKIRI", "DODGE"]:
		focus = minf(100.0, focus + 4.0)

func active_attack_profile() -> Dictionary:
	var profile := CombatRules.attack_profile(attack_kind)
	if ai_style == "oath": profile.merge(boss_strike_profile,true)
	profile.merge(weapon_strike_profile,true)
	if not is_player and CombatRules.warning_type(attack_kind) == "SWEEP":
		profile.merge({"reach":maxf(profile.reach,CombatRules.ENEMY_SWEEP_RADIUS),"width":maxf(float(profile.get("width",0)),CombatRules.ENEMY_SWEEP_WIDTH),"height":.18,"thickness":.25,"radial":true},true)
	return profile

func oath_animation_marker() -> void:
	# Presentation marker only. Fighter's timer remains the sole melee resolver.
	if ai_style == "oath": journal.record("oath_animation_marker", {"serial":attack_serial})

func presentation_weapon() -> Node3D:
	if weapon_controller != null and weapon_controller.mode != "sword":
		return weapon_controller.models[weapon_controller.mode]
	var equipment := get_node_or_null("OathEquipment")
	if equipment != null:
		if equipment.mode == "polearm": return equipment.polearm
		if equipment.mode == "gun": return equipment.gun
		if equipment.mode == "sheathed" and equipment.sheathed_sword != null: return equipment.sheathed_sword
	return katana_model

func blade_segment() -> PackedVector3Array:
	if weapon_controller != null and weapon_controller.mode in ["hammer","spear"]: return weapon_controller.segment()
	var weapon := presentation_weapon()
	var equipment := get_node_or_null("OathEquipment")
	if equipment != null and equipment.mode == "polearm":
		return PackedVector3Array([weapon.to_global(Vector3(0,1.12,0)),weapon.to_global(Vector3(.155,2.04,0))])
	if equipment != null and equipment.mode == "gun":
		return PackedVector3Array([weapon.global_position,equipment.gun_muzzle()])
	return PackedVector3Array([weapon.to_global(Vector3(-.12,.025,0)),weapon.to_global(Vector3(.49,.025,0))])

func has_peril_armor() -> bool:
	return not is_player and attack_left > 0.0 and not CombatRules.warning_type(attack_kind).is_empty()

func protected_posture_sequence() -> bool:
	if lightning!=null and (lightning.charged or lightning.shock_left>0): return true
	if has_peril_armor() or captured_by_father() or prone_waiting or prone_left > 0 or roll_recovery_left > 0: return true
	if ai_style == "father" and enemy_ai != null and enemy_ai.read_counter != null:
		return enemy_ai.read_counter.state == "vault" or (enemy_ai.read_counter.state == "recover" and journal.elapsed < enemy_ai.read_counter.until) or (attack_kind == "father_backstab" and attack_left > 0)
	return false

func finish_posture_recovery() -> void:
	posture = 0
	posture_reset_pending = false
	recovery_wait = CombatRules.POSTURE_DELAY
	journal.record("posture_recovery_reset",{})

func receive_attack(damage: Dictionary, kind: String = "light", attacker: Fighter = null) -> String:
	var hearts_before := hearts
	var rolling := roll_recovery_left > 0
	var saved_roll := {"left":roll_recovery_left,"elapsed":roll_elapsed,"direction":roll_direction,"heading":roll_start_heading,"body_heading":roll_body_heading,"clock":roll_previous_clock,"rotation":visual.rotation} if rolling else {}
	var was_down := prone_waiting or prone_left > 0 or roll_recovery_left > 0
	var fallen_variant := floor_variant
	var falling := prone_left
	var clip := str(anim_player.current_animation)
	var clip_time := anim_player.current_animation_position
	var result := receive_attack_internal(damage,kind,attacker)
	var new_knockdown: bool = kind in ["father_backstab","lightning"] or (is_instance_valid(attacker) and not attacker.is_player and damage.hp > 0 and CombatRules.enemy_peril_health(kind) != Vector2.ZERO)
	if rolling and hearts == hearts_before and hp > 0 and not combat_locked and result == "HIT" and not new_knockdown:
		# Ordinary damage still lands, but must not replace a half-finished roll
		# with a fresh prone hold. A new perilous knockdown can interrupt it.
		floor_variant = fallen_variant; prone_left = 0; prone_waiting = false
		roll_recovery_left = saved_roll.left; roll_elapsed = saved_roll.elapsed
		roll_direction = saved_roll.direction; roll_start_heading = saved_roll.heading; roll_body_heading = saved_roll.body_heading
		stagger_left = 0; special_hit_left = 0; reaction_left = roll_recovery_left
		roll_previous_clock = saved_roll.clock; roll_clock_manual = true
		anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		visual.rotation_order = EULER_ORDER_YZX; visual.rotation = saved_roll.rotation
		anim_player.play(clip,0); anim_player.seek(roll_elapsed,true)
		if posture >= max_posture: posture_reset_pending = true
		return result
	if not is_player and ai_style!="training": initiative.defended(result)
	# Further hits deal their normal damage, but must not reset a downed player
	# upright through the generic hit/stagger animation.
	if was_down and hp > 0 and hearts == hearts_before and hearts > 0 and not combat_locked and result not in ["DODGE","SEALED"]:
		floor_variant = fallen_variant
		prone_waiting = true; prone_left = falling; roll_recovery_left = 0
		reaction_left = maxf(.10,falling)
		visual.rotation_order = EULER_ORDER_YXZ
		if falling > 0:
			anim_player.play(clip,.0); anim_player.seek(clip_time,true)
		else:
			var lying := floor_euler()
			visual.rotation.x = lying.x; visual.rotation.z = lying.z; visual.position.y = .23
			anim_player.play(floor_hold_clip(),.02)
	return result

func receive_attack_internal(damage: Dictionary, kind: String = "light", attacker: Fighter = null) -> String:
	if combat_locked or hearts <= 0 or phase_transition_left > 0: return ""
	if kind=="lightning" and is_instance_valid(attacker) and attacker.ai_style=="oath":
		return lightning.receive(damage,attacker)
	var thrust := SkillCatalog.is_thrust(kind)
	var unblockable := kind in ["sweep", "grab", "lightning", "ring_burst", "art_spear_reaping", "art_hammer_quake", "father_backstab"]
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
			if is_instance_valid(attacker.base_character): attacker.base_character.pose_driver.counter_recoil_left = 0.75
			if attacker.posture >= attacker.max_posture:
				if ai_style == "father" and enemy_ai != null and enemy_ai.read_counter != null and enemy_ai.read_counter.state == "armed": attacker.posture_reset_pending = true
				else: attacker.begin_stagger()
			CombatEffects.burst(get_parent(), global_position + Vector3.UP * 0.45, "MIKIRI")
			CombatAudio.play("mikiri")
			if enemy_ai != null and enemy_ai.read_counter != null: enemy_ai.read_counter.confirm_mikiri(attacker)
			return "MIKIRI"
	if dash_left > CombatRules.DASH_DURATION - 0.13 and (not thrust or directional_dash): return "DODGE"
	if float(damage.get("hp",0)) > 0 or float(damage.get("posture",0)) > 0: combat_quiet_time = 0.0
	recovery_wait = 0.5 if guarding else CombatRules.POSTURE_DELAY
	var contact := hurt_volume.global_position
	if attacker != null:
		var incoming_blade := attacker.blade_segment()
		var guarding_blade := blade_segment()
		var closest := Geometry3D.get_closest_points_between_segments(incoming_blade[0],incoming_blade[1],guarding_blade[0],guarding_blade[1])
		# Keep the cue on the defender's visible steel, even when the broader
		# gameplay proxy authorizes contact with blades slightly apart.
		contact = (closest[0]+closest[1])*.5 if closest[0].distance_to(closest[1])<.25 else closest[1]
	if damage.has("visual_contact"): contact = damage.visual_contact
	if guarding and deflect_left > 0.0 and not unblockable:
		set_meta("last_successful_deflect_at", journal.elapsed)
		reaction_left = 0.26
		anim_player.play("parry", 0.025)
		if not bool(damage.get("no_deflect_posture",false)): posture += damage.posture * rng.randf_range(0.1, 0.2)
		if posture >= max_posture and not CombatRules.warning_type(kind).is_empty(): posture_reset_pending = true
		focus = minf(100.0, focus + 12.0)
		CombatEffects.burst(get_parent(), contact, "DEFLECT")
		CombatAudio.play("deflect")
		if posture >= max_posture: begin_stagger()
		if reversal_left > 0 and attacker != null and stagger_left <= 0:
			reversal_left = 0.0
			# Resolve the answer directly; it can itself be blocked or deflected.
			attacker.receive_attack({"hp": 45.0, "posture": 0.0 if bool(damage.get("no_deflect_posture",false)) else 70.0}, "reversal_cut", self)
		return "DEFLECT"
	if guarding and not thrust and not unblockable:
		set_meta("last_successful_block_at",journal.elapsed)
		reaction_left = 0.26
		anim_player.play("block_hit", 0.025)
		posture += damage.posture * rng.randf_range(0.9, 1.1) * CombatRules.BLOCK_POSTURE_MULTIPLIER
		if posture >= max_posture and not CombatRules.warning_type(kind).is_empty(): posture_reset_pending = true
		if not CombatRules.warning_type(kind).is_empty(): special_hit_left = CombatRules.SPECIAL_HIT_LOCK
		CombatEffects.burst(get_parent(), contact, "BLOCK")
		CombatAudio.play("block")
		if not is_player:
			var previous_hp := hp
			hp = maxf(0,hp-maxf(0,float(damage.hp))*(1.0-CombatRules.ENEMY_BLOCK_PROTECTION))
			if training_invulnerable: hp = maxf(1,hp)
			if previous_hp>hp: damage_received.emit(previous_hp-hp)
			if hp<=0:
				lose_heart()
				return "BLOCK"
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
	if previous_hp > hp:
		if is_instance_valid(base_character): base_character.pose_driver.notify_hit(kind, previous_hp - hp)
		damage_received.emit(previous_hp - hp)
	# Thrust bonus applies only to a landed hit: deflect, Mikiri and dodge
	# returned above, so their existing counter/posture behavior is preserved.
	posture = minf(max_posture, posture + damage.posture * (CombatRules.THRUST_POSTURE_MULTIPLIER if thrust else 1.0))
	if boss_recovery_left <= 0 and posture >= max_posture and (protected_posture_sequence() or not CombatRules.warning_type(kind).is_empty() or kind == "father_backstab"): posture_reset_pending = true
	if hp <= 0.0:
		lose_heart()
	elif is_player and is_instance_valid(attacker) and not attacker.is_player and damage.hp > 0 and CombatRules.enemy_peril_health(kind) != Vector2.ZERO:
		begin_peril_knockdown(attacker)
		return "HIT"
	elif boss_recovery_left > 0:
		journal.record("boss_recovery_armored_hit",{"hp":hp,"posture":posture})
		return "HIT"
	elif kind == "father_backstab" and is_instance_valid(attacker) and attacker.ai_style == "father":
		clear_actions(); stagger_left = 0; guarding = false; reaction_left = .3
	elif stagger_left > 0.0:
		return "HIT"
	elif has_peril_armor():
		# Damage still lands, but repeated slashes cannot flinch a committed
		# special out of its preparation, strike or recovery animation.
		journal.record("armored_hit", {"kind": attack_kind, "hp": hp, "posture": posture})
	elif posture >= max_posture:
		begin_stagger()
	elif not is_player and initiative.resists_basic(kind):
		journal.record("committed_hit",{"kind":attack_kind,"serial":attack_serial})
		return "HIT"
	elif not is_player and kind in initiative.BASIC and reaction_left>0:
		# A second light hit still hurts, but cannot restart an existing flinch.
		journal.record("hit_reaction_preserved",{"remaining":reaction_left})
	else:
		if attack_left>0: journal.record("hit_interrupt",{"kind":attack_kind,"serial":attack_serial})
		initiative.counter_until = -1
		clear_actions()
		guarding = false
		reaction_left = CombatRules.SWEEP_HIT_LOCK if kind == "sweep" else 0.3
		anim_player.play("hit", 0.035)
	if hp > 0 and stagger_left <= 0 and not has_peril_armor():
		if not CombatRules.warning_type(kind).is_empty():
			special_hit_left = CombatRules.SWEEP_HIT_LOCK if kind == "sweep" else CombatRules.SPECIAL_HIT_LOCK
		if damage.hp > 0 or (thrust and damage.posture > 0):
			knockback_direction = global_position - attacker.global_position if is_instance_valid(attacker) else visual.global_basis.z
			knockback_direction.y = 0
			if knockback_direction.length_squared() < 0.001: knockback_direction = visual.global_basis.z
			knockback_direction = knockback_direction.normalized()
			knockback_left = CombatRules.THRUST_KNOCKBACK_DURATION
			knockback_speed = CombatRules.THRUST_KNOCKBACK_SPEED if thrust else CombatRules.HIT_KNOCKBACK_SPEED
			if kind == "art_one_mind" and is_instance_valid(attacker) and attacker.arsenal != null:
				knockback_speed = 1.25
	return "HIT"

func begin_stagger() -> void:
	if boss_recovery_left > 0: return
	if combat_locked or hearts <= 0 or stagger_left > 0.0: return
	if protected_posture_sequence() and posture >= max_posture:
		posture_reset_pending = true
		return
	clear_actions()
	posture = max_posture
	journal.record("posture_break", {"hp": hp, "hearts": hearts})
	stagger_left = STAGGER_DURATION if is_player and combatant_state == null else CombatRules.DEATHBLOW_WINDOW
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
	if hp > 0:
		journal.record("heart_loss_rejected",{"reason":"vitality_remaining","hp":hp,"posture":posture})
		return
	journal.record("heart_lost",{"reason":"vitality_depleted","hearts_before":hearts})
	if lightning!=null: lightning.reset()
	posture_reset_pending = false
	clear_actions()
	reaction_left = 0.0
	stagger_left = 0.0
	attack_done = true
	hearts -= 1
	if ai_style=="oath" and not is_player and hearts>0: oath_phase_pending = BossMovesets.encounter_phase(self)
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
	animation_builder.build_motion_refinements(library)
