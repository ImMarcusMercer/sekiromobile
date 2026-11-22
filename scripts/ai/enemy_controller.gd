class_name EnemyAIController
extends RefCounted

enum State { OBSERVE, APPROACH, CIRCLE, GUARD, DEFLECT, PRESSURE, ATTACK, COUNTERATTACK, EVADE, PUNISH, RECOVER, POSTURE_BROKEN, PHASE_TRANSITION }
var actor: Fighter
var profile: AICombatProfile
var perception := CombatPerception.new()
var state := State.OBSERVE
var state_since := 0.0
var next_decision := 0.0
var next_pressure := 0.0
var next_counter := 0.0
var next_evade := 0.0
var observed := {}
var opening := {"severity":0,"reason":"none"}
var aggression_score := 0.0
var defensive_priority := 0.0
var combo_count := 0
var last_attack := -1
var sampled_phase := -1
var recognized := false
var decision_count := 0
var defensive_decisions := 0
var offensive_decisions := 0
var continuation_pending := false

func setup(fighter: Fighter) -> void:
	actor = fighter
	profile = AICombatProfile.for_actor(actor)
	next_pressure = actor.journal.elapsed + profile.pressure_interval

func transition(value: State, urgent := false) -> void:
	if state == value: return
	if not urgent and actor.journal.elapsed - state_since < 0.10: return
	state = value
	state_since = actor.journal.elapsed
	actor.journal.record("ai_state", {"state":State.keys()[state],"opening":opening.reason})

func tick(delta: float) -> void:
	if not is_instance_valid(actor.opponent) or actor.ai_style == "training": return
	if sampled_phase != BossMovesets.phase(actor):
		sampled_phase = BossMovesets.phase(actor)
		profile = AICombatProfile.for_actor(actor)
	observed = perception.observe(actor, delta, profile.reaction_delay)
	opening = CombatPerception.opening(observed)
	if actor.phase_transition_left > 0:
		transition(State.PHASE_TRANSITION,true)
		return
	if actor.stagger_left > 0:
		transition(State.POSTURE_BROKEN,true)
		return
	if actor.move_sequence != null and actor.move_sequence.step(delta):
		transition(State.ATTACK if actor.attack_left > 0 and not actor.attack_done else State.RECOVER,true)
		return
	if actor.combat_locked or actor.hearts <= 0 or actor.opponent.hearts <= 0: return
	if actor.attack_left > 0 or actor.reaction_left > 0 or actor.special_hit_left > 0 or (actor.anim_player.current_animation == "stagger_recover" and actor.anim_player.is_playing()):
		if actor.weapon_controller == null or not actor.weapon_controller.owns_contact(): actor.move_axis = Vector2.ZERO
		transition(State.ATTACK if actor.attack_left > 0 and not actor.attack_done else State.RECOVER,true)
		return
	if actor.weapon_controller != null and actor.weapon_controller.busy():
		transition(State.RECOVER,true)
		return
	var offset := actor.opponent.global_position - actor.global_position
	offset.y = 0
	var distance := offset.length()
	if observed.is_empty():
		actor.move_axis = EnemyBrain.steer(actor, Vector2(offset.x,offset.z).normalized() * 0.3)
		transition(State.OBSERVE)
		return
	# Guard is a real command. Raising it never grants an automatic perfect parry.
	var incoming := bool(observed.attacking) and not bool(observed.recovery)
	var impact := float(observed.impact) - (actor.journal.elapsed - float(observed.at))
	var unsuitable: bool = observed.kind in ["sweep","grab","lightning","ring_burst"]
	var humanoid := actor.ai_style not in ["hound","rooster","dragon","demon"]
	if incoming and distance <= 4.5 and humanoid:
		if unsuitable and actor.journal.elapsed >= next_evade and actor.journal.can_act(actor):
			next_evade = actor.journal.elapsed + 1.4
			if actor.rng.randf() < profile.evasion:
				var away := EnemyBrain.steer(actor,-Vector2(offset.x,offset.z).normalized())
				if away.length() > 0.1 and actor.start_dash(away):
					transition(State.EVADE,true)
					return
		if not unsuitable:
			var raised := not actor.guarding
			actor.begin_guard()
			if raised: actor.deflect_left = 0.0
			transition(State.GUARD)
			if actor.guarding and impact > 0 and impact <= 0.12 and actor.ai_deflected_serial != int(observed.serial):
				actor.ai_deflected_serial = int(observed.serial)
				var accuracy := clampf(profile.deflect_accuracy + (profile.prediction * 0.15 if observed.predictable else 0.0), 0.05,0.85)
				if actor.rng.randf() < accuracy:
					actor.deflect_left = CombatRules.DEFLECT_WINDOW
					actor.anim_player.play("deflect",0.06)
					transition(State.DEFLECT,true)
	if actor.journal.elapsed < next_decision: return
	next_decision = actor.journal.elapsed + profile.decision_interval
	decision_count += 1
	recognized = opening.severity > 0 and actor.rng.randf() < profile.recognition
	if continuation_pending and opening.severity < 2:
		continuation_pending = false
		combo_count = 0
		next_pressure = actor.journal.elapsed + profile.pressure_interval
	aggression_score = profile.aggression + (0.25 * float(opening.severity) if recognized else 0.0)
	aggression_score += minf(float(observed.guard_duration) / 4.0, 0.65)
	if observed.adapted: aggression_score += profile.prediction * 0.2
	defensive_priority = profile.discipline + (0.45 if incoming else 0.0) + actor.posture / maxf(1.0,actor.max_posture) * 0.3
	var counter_at := maxf(float(actor.get_meta("last_successful_deflect_at",-100.0)),float(actor.get_meta("last_successful_block_at",-100.0)))
	perception.last_defended_at = counter_at
	var counter_ready := actor.journal.elapsed >= next_counter and actor.journal.elapsed - counter_at < 0.9 and actor.rng.randf() < profile.counter_frequency
	var pressure_due := actor.journal.elapsed >= next_pressure
	var offense := pressure_due or counter_ready or (recognized and aggression_score > defensive_priority) or (not incoming and actor.rng.randf() < profile.aggression * 0.35)
	if incoming and not pressure_due and not (recognized and opening.severity >= 2): offense = false
	if offense:
		offensive_decisions += 1
		transition(State.COUNTERATTACK if counter_ready else (State.PUNISH if recognized and opening.severity >= 2 else State.PRESSURE))
		if counter_ready: next_counter = actor.journal.elapsed + 1.2
		# Selection uses the original ten-choice special budget and phase pools.
		if actor.ai_planned_attack.is_empty() or actor.ai_defense_left < 0:
			actor.ai_planned_attack = EnemyBrain.choose_attack(actor)
			actor.ai_planned_move = BossMoveCatalog.choose(actor,actor.ai_planned_attack)
			actor.ai_defense_left = 0.0
		var reach := BossMoveCatalog.reach(actor.ai_planned_move,actor.ai_planned_attack)
		if actor.ai_style == "oath" and actor.ai_planned_move.is_empty():
			actor.ai_planned_move = BossMoveCatalog.choose(actor,actor.ai_planned_attack)
			if actor.ai_planned_move.is_empty():
				actor.move_axis = EnemyBrain.steer(actor,Vector2(offset.x,offset.z).normalized() * (0.5 if distance > 3 else 0.0))
				return
			reach = BossMoveCatalog.reach(actor.ai_planned_move,actor.ai_planned_attack)
		if actor.weapon_controller != null and actor.ai_style != "oath":
			if actor.weapon_controller.try_attack(distance):
				after_attack()
				return
		if distance <= reach and absf(actor.opponent.global_position.y-actor.global_position.y) < 1.7:
			if actor.weapon_controller != null: actor.weapon_controller.select_weapon("sword")
			actor.end_guard()
			if actor.ai_planned_move != "":
				if actor.move_sequence.begin(actor.ai_planned_move): after_attack()
			elif actor.ai_style != "oath":
				actor.start_attack(actor.ai_planned_attack)
				if actor.attack_left > 0: after_attack()
			return
		transition(State.APPROACH)
		actor.end_guard()
		actor.move_axis = EnemyBrain.steer(actor,Vector2(offset.x,offset.z).normalized() * 0.85)
		return
	defensive_decisions += 1
	actor.move_axis = EnemyBrain.steer(actor,EnemyBrain.footwork(actor,offset,distance))
	if humanoid:
		var raised := not actor.guarding
		actor.begin_guard()
		if raised: actor.deflect_left = 0
	transition(State.APPROACH if distance > profile.spacing + 1.0 else (State.GUARD if incoming else State.CIRCLE))

func after_attack() -> void:
	combo_count += 1
	var extend: bool = recognized and opening.severity >= 2 and combo_count < profile.max_combo and actor.rng.randf() < profile.combo_continuation
	continuation_pending = extend
	next_pressure = actor.journal.elapsed + (profile.reaction_delay if extend else profile.pressure_interval)
	if not extend: combo_count = 0
	actor.ai_defense_left = -1
	actor.ai_planned_attack = ""
	actor.ai_planned_move = ""
	transition(State.ATTACK,true)
