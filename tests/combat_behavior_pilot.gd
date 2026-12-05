class_name CombatBehaviorPilot
extends RefCounted

# Evaluation input policy, never used by enemies or network authority.
var actor: Fighter
var behavior := "spam"
var rng := RandomNumberGenerator.new()
var next_input := 0.0
var history: Array[Dictionary] = []
var release_at := -1.0
var samples := 0

func tick(delta: float) -> void:
	var foe := actor.opponent
	var now := actor.journal.elapsed
	var offset := foe.position-actor.position
	var distance := Vector2(offset.x,offset.z).length()
	actor.move_axis = Vector2(offset.x,offset.z).normalized() if distance>2.0 else Vector2.ZERO
	if actor.prone_waiting:
		actor.command("dash",{"direction":Vector2.RIGHT}); return
	if foe.deathblow_available() and distance<2.8 and actor.journal.can_act(actor):
		# Headless harness converts an earned execution opportunity through the
		# same heart owner; cinematic staging is outside this duel evaluation.
		foe.journal.record("evaluation_deathblow",{}); foe.hp = 0; foe.lose_heart(); return
	history.append({"at":now,"attacking":foe.attack_left>0,"done":foe.attack_done,"impact":foe.attack_impact_left,"kind":foe.attack_kind,"serial":foe.attack_serial})
	while history.size()>20: history.pop_front()
	var seen := {}
	var delay := .10 if behavior=="expert" else .16
	for sample in history:
		if sample.at<=now-delay: seen = sample
	if release_at>=0 and now>=release_at:
		actor.command("light_up"); release_at = -1
	if behavior=="guard": actor.command("guard_down"); return
	if behavior=="dodge":
		if now>=next_input: actor.command("dash",{"direction":Vector2.RIGHT if rng.randf()<.5 else Vector2.LEFT}); next_input = now+.65
		return
	if behavior in ["balanced","expert","deflect"] and not seen.is_empty():
		var approaching: bool = seen.attacking and not seen.done
		var impact: float = float(seen.impact)-(now-float(seen.at))
		if approaching and distance<5.0:
			var warning := CombatRules.warning_type(str(seen.kind))
			if warning=="SWEEP" and impact<.22: actor.command("jump")
			elif warning=="GRAB" and impact<.16: actor.command("dash",{"direction":Vector2.RIGHT})
			elif warning=="THRUST" and impact<.18: actor.command("dash",{"direction":Vector2.ZERO})
			elif warning=="SHOCK" and impact<.22: actor.command("jump")
			elif impact<=.16 and not actor.guarding: actor.command("guard_down")
			actor.move_axis = Vector2.ZERO
			return
		actor.command("guard_up")
		if actor.hp<actor.health_cap()*.40 and not approaching and actor.journal.can_act(actor): actor.command("item",{"id":"vitality_flask"})
		if behavior=="deflect" and not bool(seen.done): return
	if now<next_input: return
	next_input = now+(.09 if behavior=="spam" else (.3 if behavior=="random" else .40))
	if behavior=="random":
		match rng.randi_range(0,5):
			0: actor.command("guard_down")
			1: actor.command("guard_up"); actor.command("heavy")
			2: actor.command("dash",{"direction":Vector2.RIGHT})
			3: actor.command("jump")
			_: actor.command("guard_up"); actor.command("light_down"); release_at = now+.025
	else:
		actor.command("guard_up"); actor.command("light_down"); release_at = now+.025
