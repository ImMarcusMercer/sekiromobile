class_name BossMoveSequence
extends RefCounted

var actor: Fighter
var active_id := ""
var generation := 0
var next_step := 0
var waiting := -1.0
var recovery_left := -1.0
var starting_phase := 1
var cooldowns := {}
var used := {}
var effects: BossMoveEffects
var special_ticket := -1
var consumed_ticket := -1
var timeline: RefCounted

func available(id: String) -> bool:
	if not BossMoveCatalog.valid(id): return false
	var move: Dictionary = BossMoveCatalog.MOVES[id]
	if move.get("storm_only",false) and BossMovesets.encounter_phase(actor)!=3: return false
	if move.has("range") and is_instance_valid(actor.opponent):
		var distance := actor.global_position.distance_to(actor.opponent.global_position)
		if distance < move.range.x or distance > move.range.y: return false
	if BossMovesets.phase(actor) > int(move.get("max_phase",2)): return false
	if move.get("strict_hp",false) and actor.hp / maxf(actor.max_hp,1) >= float(move.hp_below): return false
	if move.has("wave") and int(actor.get_meta("beast_wave", 0)) != int(move.wave): return false
	if float(move.get("hp_below", 1.0)) < actor.hp / maxf(actor.max_hp, 1.0): return false
	if move.get("condition", "") == "healing" and actor.opponent.healing_left <= 0: return false
	if move.get("condition", "") == "once" and used.has(id): return false
	if move.get("condition", "") == "counter_deflect" and actor.journal.elapsed - float(actor.get_meta("last_successful_deflect_at", -100.0)) > 3.0: return false
	if move.get("condition", "") == "deflected" and actor.journal.elapsed - float(actor.get_meta("last_deflected_at", -100.0)) > 3.0: return false
	return str(actor.get_meta("named_move_style", actor.ai_style)) == move.style and BossMovesets.phase(actor) >= int(move.phase) and actor.journal.elapsed >= float(cooldowns.get(id, 0.0))

func begin(id: String) -> bool:
	if active_id != "" or not available(id) or not actor.journal.can_act(actor): return false
	if BossMoveCatalog.MOVES[id].category == "special" and (special_ticket <= consumed_ticket or special_ticket != actor.ai_attack_step): return false
	if BossMoveCatalog.MOVES[id].category == "special": consumed_ticket = special_ticket
	active_id = id
	generation += 1
	used[id] = true
	actor.set_meta("last_named_move", id)
	next_step = 0
	waiting = -1.0
	recovery_left = -1.0
	starting_phase = BossMovesets.phase(actor)
	actor.end_guard()
	actor.journal.record("move_started", {"move": id, "phase": starting_phase})
	if BossMoveCatalog.MOVES[id].get("timeline",false):
		cooldowns[id] = actor.journal.elapsed + float(BossMoveCatalog.MOVES[id].cooldown)
		timeline = preload("res://scripts/oath_timeline.gd").new()
		return timeline.begin(self,BossMoveCatalog.MOVES[id])
	if float(BossMoveCatalog.MOVES[id].steps[0].delay) <= 0 and not launch_step(): return false
	cooldowns[id] = actor.journal.elapsed + float(BossMoveCatalog.MOVES[id].cooldown)
	return true

func launch_step() -> bool:
	var step: Dictionary = BossMoveCatalog.MOVES[active_id].steps[next_step]
	if step.has("effect") or not CombatRules.warning_type(str(step.get("attack", ""))).is_empty():
		if not is_instance_valid(effects):
			effects = BossMoveEffects.new()
			effects.actor = actor
			actor.add_child(effects)
	if step.has("effect"):
		actor.attack_left = effects.begin(step)
	else:
		if step.get("pose","") == "dragon_slash":
			var profile := CombatRules.attack_profile(step.attack)
			actor.start_attack(step.attack,-1,{"weapon_attack":true,"profile":profile,"startup":profile.startup,"recovery":profile.recovery,"clip":"arsenal/dragon_flash_slash"})
		else: actor.start_attack(step.attack, BossMoveCatalog.step_duration(step).x)
		if is_instance_valid(effects): effects.show_melee_tell(step.attack)
	if actor.attack_left <= 0:
		cancel("start_rejected")
		return false
	actor.journal.record("move_step", {"move": active_id, "index": next_step, "attack": step.get("attack", step.get("effect", "")), "serial": actor.attack_serial})
	next_step += 1
	waiting = -1.0
	return true

# Called from the normal enemy physics tick. Scene pause freezes it naturally.
func step(delta: float) -> bool:
	if active_id == "": return false
	if actor.hearts <= 0 or actor.combat_locked or actor.stagger_left > 0 or actor.reaction_left > 0 or actor.special_hit_left > 0 or not is_instance_valid(actor.opponent) or actor.opponent.hearts <= 0 or BossMovesets.phase(actor) != starting_phase:
		actor.clear_actions()
		return true
	if timeline != null: return timeline.step(delta)
	var move: Dictionary = BossMoveCatalog.MOVES[active_id]
	var offset := actor.opponent.global_position - actor.global_position
	var forward := Vector2(offset.x, offset.z).normalized()
	actor.move_axis = EnemyBrain.steer(actor, Vector2(-forward.y, forward.x) * float(move.orbit))
	if actor.attack_left > 0 or (is_instance_valid(effects) and effects.busy()): return true
	actor.scripted_effect_active = false
	if next_step >= move.steps.size():
		actor.move_axis = Vector2.ZERO
		if recovery_left < 0:
			recovery_left = maxf(0.0, float(move.recovery) - BossMoveCatalog.step_duration(move.steps.back()).y)
			actor.journal.record("move_recovery", {"move": active_id, "extra": recovery_left})
		recovery_left = maxf(0.0, recovery_left - delta)
		if recovery_left <= 0: cancel("finished")
		return true
	if waiting < 0: waiting = float(move.steps[next_step].delay)
	waiting = maxf(0.0, waiting - delta)
	if waiting > 0: return true
	# Do not start a follow-up through a wall or chase a dodge with an instant hit.
	# Normal geometry and each attack's complete startup still determine contact.
	if offset.length() > BossMoveCatalog.step_reach(move.steps[next_step]) + 0.65:
		cancel("target_out_of_range")
		return true
	launch_step()
	return true

func cancel(reason := "interrupted") -> void:
	if timeline != null:
		timeline.cancel()
		timeline = null
	if active_id != "":
		actor.journal.record("move_finished", {"move": active_id, "reason": reason})
		actor.move_axis = Vector2.ZERO
	if is_instance_valid(effects): effects.clear()
	actor.scripted_effect_active = false
	active_id = ""
	next_step = 0
	waiting = -1.0
	recovery_left = -1.0

func reset() -> void:
	cancel("reset")
	cooldowns.clear()
	used.clear()
	special_ticket = -1
	consumed_ticket = -1
	for key in ["last_deflected_at", "last_successful_deflect_at"]:
		if actor.has_meta(key): actor.remove_meta(key)

