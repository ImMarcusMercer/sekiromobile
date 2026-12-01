class_name CombatJournal
extends RefCounted

enum State { IDLE, AIRBORNE, CHARGING, ATTACKING, GUARDING, DASHING, USING_ITEM, HIT, STAGGERED, LOCKED, DEAD }
var events: Array[Dictionary] = []
var tick := 0
var elapsed := 0.0
var sequence := 0
var state := State.IDLE

func record(action: String, payload: Dictionary = {}) -> void:
	sequence += 1
	events.append({"seq": sequence, "tick": tick, "time": snappedf(elapsed, 0.000001), "action": action, "data": payload.duplicate(true)})
	if events.size() > 256: events.pop_front()

func step(fighter: Fighter, delta: float) -> void:
	tick += 1
	elapsed += delta
	var next := State.IDLE
	if fighter.hearts <= 0: next = State.DEAD
	elif fighter.combat_locked or fighter.phase_transition_left > 0: next = State.LOCKED
	elif fighter.stagger_left > 0: next = State.STAGGERED
	elif fighter.healing_left > 0: next = State.USING_ITEM
	elif fighter.boss_recovery_left > 0: next = State.USING_ITEM
	elif fighter.reaction_left > 0 or fighter.special_hit_left > 0: next = State.HIT
	elif fighter.dash_left > 0: next = State.DASHING
	elif fighter.attack_left > 0: next = State.ATTACKING
	elif fighter.light_pending: next = State.CHARGING
	elif fighter.guarding: next = State.GUARDING
	elif not fighter.is_on_floor(): next = State.AIRBORNE
	if next != state:
		state = next
		record("state", {"value": State.keys()[state]})

func can_act(fighter: Fighter) -> bool:
	if fighter.captured_by_father(): return false
	if fighter.boss_recovery_left > 0: return false
	return fighter.hearts > 0 and fighter.phase_transition_left <= 0 and not fighter.combat_locked and not fighter.art_preparing and not fighter.prone_waiting and fighter.prone_left <= 0 and fighter.roll_recovery_left <= 0 and fighter.stagger_left <= 0 and fighter.special_hit_left <= 0 and fighter.reaction_left <= 0 and fighter.healing_left <= 0 and fighter.dash_left <= 0 and fighter.attack_left <= 0
