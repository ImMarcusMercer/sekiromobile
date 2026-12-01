class_name NetworkPracticeWorld
extends Node3D

# Authority scene and snapshot-only client actors. UI/input devices attach later.
var config: Dictionary
var authority: CombatAuthority
var fighters: Dictionary = {}
var last_tick := -1
var acknowledgments: Dictionary = {}
var event_acknowledgments: Dictionary = {}
var network: NetworkManager
var result: Dictionary = {}
var last_impact_serial := 0
var confirmed_impacts := 0
var feedback_serial := 0
var last_feedback_serial := 0
var feedback: Dictionary = {}
var motion_buffer := NetworkMotionBuffer.new()
var presentation_roots: Dictionary = {}
var authoritative_poses: Dictionary = {}
var content_ready := false
var initial_snapshot_received := false
var ready_reported := false

func _ready() -> void:
	network = get_parent()
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(30, 1, 30)
	collision.shape = shape
	floor_body.position.y = -0.5
	floor_body.add_child(collision)
	add_child(floor_body)
	var safety:=ArenaSafety.new()
	safety.configure(5)
	add_child(safety)
	if multiplayer.is_server():
		authority = CombatAuthority.new()
		add_child(authority)
		authority.set_physics_process(false)
		authority.configure(config.id, config.epoch)
		authority.execution_impact.connect(publish_impact)
	var ids: Array = config.participants.keys()
	ids.sort_custom(func(a, b): return config.participants[a].slot < config.participants[b].slot)
	for id in ids:
		var fighter := Fighter.new()
		fighter.is_player = true
		fighter.use_profile_character = false
		fighter.base_character_model = str(config.participants[id].get("character","original"))
		fighter.combatant_state = CombatantState.private_practice(config.id, config.participants[id].slot,
			config.participants[id].arts, config.participants[id].items)
		if authority == null:
			var presentation := Node3D.new()
			presentation.name = "ReplicaPresentation%d" % int(id)
			add_child(presentation)
			presentation.add_child(fighter)
			presentation_roots[id] = presentation
		else: add_child(fighter)
		fighter.position = Vector3(0, 0.05, 2 if config.participants[id].slot == 0 else -2)
		fighter.visual.rotation.y = 0 if config.participants[id].slot == 0 else PI
		if authority != null: authority.register_fighter(id, fighter)
		else:
			fighter.externally_simulated = true
			fighter.network_replica = true
			fighter.set_physics_process(false)
		fighters[id] = fighter
		if authority != null:
			fighter.struck.connect(func(victim, outcome): publish_feedback(id, victim, outcome))
	if authority == null:
		var pair := fighters.values()
		pair[0].opponent = pair[1]
		pair[1].opponent = pair[0]
	if DisplayServer.get_name() != "headless" and config.participants.has(multiplayer.get_unique_id()):
		var view := NetworkPracticeView.new()
		view.name = "PracticeView"
		add_child(view)
	# Wait for collision objects to enter the physics world before acknowledging.
	await get_tree().physics_frame
	if not is_inside_tree(): return
	# Upload the visible models/HUD and finish their first shader frame while
	# both ENet peers still use the loading grace, before starting countdown.
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
	content_ready = true
	if authority != null: publish(true)
	report_loading_ready()

func report_loading_ready() -> void:
	if ready_reported or not content_ready or not is_inside_tree(): return
	if authority == null and not initial_snapshot_received: return
	if network.state != "loading": return
	ready_reported = true
	network.match_flow.scene_ready(config.id)

func _physics_process(delta: float) -> void:
	if authority == null or network.state != "running": return
	authority._physics_process(delta)
	var defeated: Array = []
	for id in fighters:
		if fighters[id].hearts <= 0: defeated.append(id)
	if not defeated.is_empty() and authority.execution.is_empty():
		var winner := 0
		for id in fighters:
			if not defeated.has(id): winner = int(id)
		finish_match(winner)
		return
	if authority.tick % 3 == 0: publish(false)

func _process(_delta: float) -> void:
	if authority != null or not result.is_empty(): return
	var poses := motion_buffer.sample(Time.get_ticks_msec() / 1000.0)
	for id in poses:
		var actor: Fighter = fighters[id]
		presentation_roots[id].position = poses[id].position - actor.position
		actor.visual.rotation.y = poses[id].facing

func displayed_position(id: int) -> Vector3:
	return fighters[id].global_position - global_position

func finish_match(winner: int) -> void:
	if authority == null or not result.is_empty(): return
	var outcome := {"match": config.id, "epoch": config.epoch, "tick": authority.tick, "winner": winner}
	# Final state and result use the same reliable channel, in that order.
	publish(true)
	for id in fighters:
		if id != 1: network._match_result.rpc_id(id, outcome)
	apply_result(outcome)

func apply_result(outcome: Dictionary) -> void:
	if not result.is_empty() or outcome.size() != 4: return
	if outcome.get("match") != config.id or outcome.get("epoch") != config.epoch: return
	if not outcome.get("tick") is int or not outcome.get("winner") is int: return
	if outcome.winner != 0 and not fighters.has(outcome.winner): return
	result = outcome.duplicate(true)
	motion_buffer.clear()
	for root in presentation_roots.values(): root.position = Vector3.ZERO
	network.state = "finished"
	var own := multiplayer.get_unique_id()
	network.status = "Draw" if outcome.winner == 0 else ("Victory" if outcome.winner == own else "Defeat")
	if network.dedicated: network.status = "Practice match finished."
	for actor in fighters.values():
		actor.move_axis = Vector2.ZERO
		actor.combat_locked = true
	network.changed.emit()

func snapshot() -> Dictionary:
	var actors := {}
	for id in fighters:
		var fighter: Fighter = fighters[id]
		actors[id] = {"position": fighter.position, "velocity": fighter.velocity,
			"facing": fighter.visual.rotation.y, "hp": fighter.hp, "posture": fighter.posture,
			"hearts": fighter.hearts, "focus": fighter.focus, "guard": fighter.guarding,
			"attack": fighter.attack_kind, "serial": fighter.attack_serial,
			"attack_left": fighter.attack_left, "stagger": fighter.stagger_left,
			"locked": fighter.combat_locked,
			"impact_left": fighter.attack_impact_left, "attack_done": fighter.attack_done,
			"healing": fighter.healing_left, "item": fighter.pending_item,
			"item_cooldown": fighter.item_cooldown, "arts_cooldown": fighter.art_cooldowns.duplicate(),
			"stock": fighter.combatant_state.temporary_allowances.duplicate(),
			"confirmed_item": fighter.combatant_state.confirmed_sequence,
			"buff": fighter.buff_id, "buff_left": fighter.buff_left,
			"dash": fighter.dash_left, "reaction": fighter.reaction_left,
			"deflect": fighter.deflect_left, "special_hit": fighter.special_hit_left,
			"charge": fighter.light_pending, "held": fighter.light_held,
			"hold_time": fighter.hold_time, "airborne": fighter.was_airborne,
			"art_preparing":fighter.art_preparing,"prone":fighter.prone_left,
			"floor_wait":fighter.prone_waiting,"roll_left":fighter.roll_recovery_left,"roll_direction":fighter.roll_direction,
			"lunge": fighter.thrust_lunge_left, "mikiri": fighter.mikiri_left,
			"posture_reset":fighter.posture_reset_pending,"stomp_pose":fighter.stomp_pose_left,
			"floor_variant":fighter.floor_variant,"boss_recovery":fighter.boss_recovery_left,
			"boss_recovery_cooldown":fighter.boss_recovery_cooldown,"boss_recovery_charges":fighter.boss_recovery_charges,
			"grounded": fighter.is_on_floor(), "playback": fighter.anim_player.get_playing_speed(),
			"clip": str(fighter.anim_player.current_animation),
			"time": fighter.anim_player.current_animation_position,
			"ack": authority.participants[id].ack,
			"event_ack": authority.participants[id].event_ack}
	return {"match": config.id, "epoch": config.epoch, "tick": authority.tick, "actors": actors}

func publish(initial: bool) -> void:
	var state := snapshot()
	var packet := var_to_bytes(state).compress(FileAccess.COMPRESSION_DEFLATE)
	for id in fighters:
		if id == 1: continue
		if initial: network._initial_state.rpc_id(id, state)
		else: network._world_state.rpc_id(id, packet)

func apply_snapshot(state: Dictionary) -> void:
	if authority != null or state.get("match") != config.id or state.get("epoch") != config.epoch: return
	if not state.get("tick") is int or state.tick <= last_tick: return
	if not state.get("actors") is Dictionary or state.actors.size() != fighters.size(): return
	for id in fighters:
		if not state.actors.has(id): return
	var snap := last_tick < 0
	for id in fighters:
		var actor: Fighter = fighters[id]
		var data: Dictionary = state.actors[id]
		if actor.hearts != data.hearts or actor.combat_locked != data.locked: snap = true
		if actor.position.distance_to(data.position) > 4.0: snap = true
		if actor.combat_locked: snap = true # Paired staging follows the authoritative pose immediately.
	last_tick = state.tick
	authoritative_poses.clear()
	for id in fighters:
		var actor: Fighter = fighters[id]
		var data: Dictionary = state.actors[id]
		if actor.combat_locked and not data.locked: actor.restore_standing_pose()
		if actor.roll_recovery_left>0 and float(data.get("roll_left",0))<=0: actor.visual.rotation.z = 0
		if (actor.prone_waiting or actor.prone_left > 0 or actor.roll_recovery_left > 0) and float(data.prone)<=0 and not data.get("floor_wait",false) and float(data.get("roll_left",0))<=0:
			actor.visual.rotation.x = 0
			actor.visual.rotation.z = 0
			actor.visual.position.y = 0
		actor.combat_locked = data.locked
		actor.position = data.position
		authoritative_poses[id] = {"position": data.position, "facing": data.facing}
		actor.velocity = data.velocity
		actor.replicated_grounded = data.grounded
		actor.visual.rotation.y = data.facing
		if actor.hp > float(data.hp) and is_instance_valid(actor.base_character):
			actor.base_character.pose_driver.notify_hit(str(actor.opponent.attack_kind), actor.hp - float(data.hp))
		actor.hp = data.hp
		actor.posture = data.posture
		actor.hearts = data.hearts
		actor.focus = data.focus
		actor.guarding = data.guard
		actor.attack_kind = data.attack
		actor.attack_serial = data.serial
		actor.attack_left = data.attack_left
		actor.stagger_left = data.stagger
		actor.attack_impact_left = data.impact_left
		actor.attack_done = data.attack_done
		actor.healing_left = data.healing
		actor.pending_item = data.item
		actor.item_cooldown = data.item_cooldown
		actor.art_cooldowns = data.arts_cooldown.duplicate()
		actor.combatant_state.temporary_allowances = data.stock.duplicate()
		actor.combatant_state.confirmed_sequence = data.confirmed_item
		actor.buff_id = data.buff
		actor.buff_left = data.buff_left
		actor.dash_left = data.dash
		actor.reaction_left = data.reaction
		actor.deflect_left = data.deflect
		actor.special_hit_left = data.special_hit
		actor.light_pending = data.charge
		actor.light_held = data.held
		actor.hold_time = data.hold_time
		actor.art_preparing = data.art_preparing
		actor.prone_left = data.prone
		actor.prone_waiting = data.get("floor_wait",false)
		actor.roll_recovery_left = data.get("roll_left",0.0)
		actor.roll_direction = data.get("roll_direction",Vector3.ZERO)
		actor.visual.rotation_order = EULER_ORDER_YZX if actor.roll_recovery_left>0 else EULER_ORDER_YXZ
		actor.was_airborne = data.airborne
		actor.thrust_lunge_left = data.lunge
		actor.mikiri_left = data.mikiri
		actor.posture_reset_pending = bool(data.get("posture_reset",false))
		actor.stomp_pose_left = float(data.get("stomp_pose",0.0))
		actor.floor_variant = str(data.get("floor_variant",""))
		actor.boss_recovery_left = float(data.get("boss_recovery",0.0))
		actor.boss_recovery_cooldown = float(data.get("boss_recovery_cooldown",0.0))
		actor.boss_recovery_charges = int(data.get("boss_recovery_charges",CombatRules.BOSS_RECOVERY_CHARGES))
		actor.flask_model.visible = actor.healing_left > 0
		acknowledgments[id] = data.ack
		event_acknowledgments[id] = data.event_ack
		if actor.anim_player.has_animation(data.clip):
			var changed_clip: bool = actor.anim_player.current_animation != data.clip
			if changed_clip: actor.anim_player.play(data.clip, 0.08)
			actor.anim_player.speed_scale = maxf(0.0, float(data.playback))
			# Let clips advance each render frame; correct only meaningful drift.
			if changed_clip or snap or absf(actor.anim_player.current_animation_position - float(data.time)) > 0.12:
				actor.anim_player.seek(data.time, true)
		actor.arsenal.sync_visuals()
	motion_buffer.push(state.tick, authoritative_poses, Time.get_ticks_msec() / 1000.0, snap)
	if snap:
		for root in presentation_roots.values(): root.position = Vector3.ZERO
	initial_snapshot_received = true
	report_loading_ready()

func _exit_tree() -> void:
	if authority != null: authority.stop()

func publish_impact(serial: int, victim: Fighter) -> void:
	var victim_id := 0
	for id in fighters:
		if fighters[id] == victim: victim_id = int(id)
	var event := {"match": config.id, "epoch": config.epoch, "serial": serial,
		"victim": victim_id, "point": victim.global_position + Vector3.UP}
	for id in fighters:
		if id != 1: network._execution_impact.rpc_id(id, event)
	apply_impact(event)

func apply_impact(event: Dictionary) -> void:
	if event.size() != 5 or event.get("match") != config.id or event.get("epoch") != config.epoch: return
	if not event.get("serial") is int or event.serial <= last_impact_serial: return
	if not event.get("victim") is int or not fighters.has(event.victim): return
	if not event.get("point") is Vector3 or not event.point.is_finite(): return
	last_impact_serial = event.serial
	confirmed_impacts += 1
	if DisplayServer.get_name() == "headless": return
	CombatEffects.burst(self, event.point, "DEATHBLOW")
	CombatEffects.flash(self, event.point, CombatEffects.FLASH, Color("#ffd6a2"), 1.5, 0.22)
	CombatAudio.play("deathblow")

func publish_feedback(attacker_id: int, victim: Fighter, outcome: String) -> void:
	var victim_id := 0
	for id in fighters:
		if fighters[id] == victim: victim_id = int(id)
	feedback_serial += 1
	var event := {"match": config.id, "epoch": config.epoch, "serial": feedback_serial,
		"attacker": attacker_id, "victim": victim_id, "outcome": outcome,
		"point": victim.global_position + Vector3.UP}
	for id in fighters:
		if id != 1: network._combat_feedback.rpc_id(id, event)
	apply_feedback(event)

func apply_feedback(event: Dictionary) -> void:
	if event.get("match") != config.id or event.get("epoch") != config.epoch: return
	if not event.get("serial") is int or event.serial <= last_feedback_serial: return
	if not fighters.has(event.get("attacker")) or not fighters.has(event.get("victim")): return
	if event.get("outcome") not in ["HIT", "BLOCK", "DEFLECT", "MIKIRI", "DODGE", "INVULNERABLE"]: return
	if not event.get("point") is Vector3 or not event.point.is_finite(): return
	last_feedback_serial = event.serial
	feedback = event.duplicate()
	feedback["expires"] = Time.get_ticks_msec() + 1000
	# Host already rendered the shared Fighter hit effects.
	if authority != null or DisplayServer.get_name() == "headless": return
	CombatEffects.burst(self, event.point, event.outcome)
	var sounds := {"HIT": "hit", "BLOCK": "block", "DEFLECT": "deflect", "MIKIRI": "mikiri"}
	if sounds.has(event.outcome): CombatAudio.play(sounds[event.outcome])
