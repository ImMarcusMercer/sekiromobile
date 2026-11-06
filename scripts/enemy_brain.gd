class_name EnemyBrain
extends RefCounted

const DEFENSE_RATIO := 0.55
const OPENING_RATIO := 0.10
const DEFLECT_CHANCE := 0.55
const BOSSES := ["warden", "storm", "illusion", "colossus", "mist", "father", "guardian", "dragon", "oath"]

static func step(actor: Fighter, delta: float) -> void:
	if actor.ai_style == "training" or actor.opponent == null or actor.opponent.hearts <= 0: return
	if actor.anim_player.current_animation == "stagger_recover" and actor.anim_player.is_playing():
		actor.move_axis = Vector2.ZERO
		return
	actor.ai_clock = maxf(0.0, actor.ai_clock - delta)
	var offset := actor.opponent.global_position - actor.global_position
	offset.y = 0
	var distance := offset.length()
	actor.move_axis = steer(actor, footwork(actor, offset, distance))
	if actor.attack_left > 0 or actor.reaction_left > 0 or actor.special_hit_left > 0: return
	if actor.ai_defense_left < 0:
		actor.ai_planned_attack = choose_attack(actor)
		var profile := CombatRules.attack_profile(actor.ai_planned_attack)
		var rate := 0.55 if actor.ai_planned_attack == "thrust" else 1.0
		var attack_time: float = (profile.startup + profile.recovery) / rate
		if not CombatRules.warning_type(actor.ai_planned_attack).is_empty(): attack_time += CombatRules.peril_windup(actor.ai_planned_attack)
		actor.ai_defense_left = attack_time * DEFENSE_RATIO / (1.0 - DEFENSE_RATIO)
		actor.ai_opening_left = (attack_time + actor.ai_defense_left) * OPENING_RATIO / (1.0 - OPENING_RATIO)
		actor.journal.record("defensive_beat", {"duration": actor.ai_defense_left, "next": actor.ai_planned_attack})
	if actor.ai_opening_left > 0 and actor.ai_clock <= 0:
		actor.ai_opening_left = maxf(0, actor.ai_opening_left - delta)
		actor.end_guard()
		actor.deflect_left = 0
		actor.move_axis *= 0.2
		return
	if actor.ai_defense_left > 0 or actor.ai_clock > 0:
		actor.ai_defense_left = maxf(0.0, actor.ai_defense_left - delta)
		if actor.ai_style not in ["hound", "rooster"]:
			var was_guarding := actor.guarding
			actor.begin_guard()
			if not was_guarding: actor.deflect_left = 0.0
			var attacker := actor.opponent
			if attacker.attack_left > 0 and attacker.attack_impact_left > 0 and attacker.attack_impact_left < 0.16 and actor.ai_deflected_serial != attacker.attack_serial:
				actor.ai_deflected_serial = attacker.attack_serial
				# Eleven reads out of twenty: a repeatable 55% response schedule.
				# Each incoming attack is considered only once.
				if (attacker.attack_serial * 7) % 20 < int(DEFLECT_CHANCE * 20):
					actor.deflect_left = CombatRules.DEFLECT_WINDOW
					actor.anim_player.play("deflect", 0.03)
		return
	# An offensive beat is one committed attack, followed by its defensive beat.
	var reach := float(CombatRules.attack_profile(actor.ai_planned_attack).reach)
	if distance <= reach and absf(actor.opponent.global_position.y - actor.global_position.y) < 1.7:
		actor.end_guard()
		actor.start_attack(actor.ai_planned_attack)
		if actor.attack_left > 0: actor.ai_defense_left = -1
	elif actor.ai_style in BOSSES and distance > 4.0 and actor.dash_cooldown <= 0:
		actor.start_dash(Vector2(offset.x, offset.z).normalized())

static func footwork(actor: Fighter, offset: Vector3, distance: float) -> Vector2:
	if distance < 0.01: return Vector2.ZERO
	var forward := Vector2(offset.x, offset.z).normalized()
	var side := Vector2(-forward.y, forward.x)
	var defending := actor.ai_defense_left != 0.0
	var reach := float(CombatRules.attack_profile(actor.ai_planned_attack).reach)
	var approach_stop := minf(1.9, reach - 0.25)
	if not defending: return forward if distance > approach_stop else Vector2.ZERO
	if actor.ai_style not in BOSSES:
		if actor.ai_style in ["hound", "rooster"] and defending and distance < 2.8: return (-forward * 0.65 + side * 0.3).limit_length()
		var phase := actor.journal.elapsed * 1.1 + float(actor.ai_attack_step) * 0.7
		var direction := 1.0 if sin(phase * 0.55 + float(actor.ai_style.hash() % 7)) >= 0 else -1.0
		var spacing := minf(2.45, reach - 0.15)
		if actor.ai_style == "hunter": spacing = 2.8
		elif actor.ai_style == "scout": spacing = 2.6
		elif actor.ai_style == "shinobi": spacing = 2.7
		var approach := clampf((distance - spacing) * 0.85, -0.48, 0.9)
		var orbit := direction * (0.30 + 0.12 * sin(phase * 1.3))
		if actor.opponent.attack_left > 0 and distance < 2.7: approach = minf(approach, -0.3)
		if distance > 5: orbit *= 0.3
		return (forward * approach + side * orbit).limit_length(0.85)
	var beat := actor.journal.elapsed / maxf(0.5, actor.ai_pressure)
	# Alternate lateral bursts with distance changes instead of holding one spot.
	var orbit := 0.35
	var preferred := 2.5
	match actor.ai_style:
		"warden": orbit = 0.3 * signf(sin(beat)); preferred = 2.7
		"storm": orbit = -0.55 * (1.0 if sin(beat * 0.45) >= 0 else -1.0); preferred = 4.2
		"illusion": orbit = 0.8 * signf(sin(beat * 1.4)); preferred = 3.1
		"colossus": orbit = 0.15; preferred = 2.3
		"mist": orbit = 0.5; preferred = 2.9
		"father": orbit = -0.6 * (1.0 if sin(beat * 0.6) >= 0 else -1.0); preferred = 3.4 if actor.opponent.attack_left > 0 else 2.5
		"guardian": orbit = 0.25 * signf(sin(beat)); preferred = 2.7
		"dragon": orbit = 0.5; preferred = 4.5
		"oath": orbit = 0.85 * signf(sin(beat * 1.7)); preferred = 2.5
	preferred += sin(beat * 1.1) * 0.28
	var movement := forward * clampf((distance - preferred) * 0.8, -0.6, 0.9) + side * orbit
	# Bridge guardians stay on the bridge while pacing across its width.
	if actor.ai_style in ["guardian", "storm"] and absf(actor.position.x) > 3.8: movement.x = -signf(actor.position.x) * 0.7
	return movement.limit_length(0.55 if actor.ai_style == "colossus" else 0.85)

# Keep footwork away from walls, pillars and arena edges. Query the real collision
# world so newly spawned reinforcements use the same reachable routes.
static func steer(actor: Fighter, desired: Vector2) -> Vector2:
	if desired.length_squared() < 0.001: return desired
	var space := actor.get_world_3d().direct_space_state
	var radius := 0.72 if actor.ai_style == "colossus" else 0.46
	for angle in [0.0, 0.65, -0.65, 1.2, -1.2, 1.57, -1.57, 2.2, -2.2]:
		var candidate := desired.rotated(angle).normalized()
		var ahead := Vector3(candidate.x, 0, candidate.y)
		var side := Vector3(-candidate.y, 0, candidate.x) * radius
		var clear := true
		for lateral in [Vector3.ZERO, side, -side]:
			var start: Vector3 = actor.global_position + Vector3.UP * 0.8 + lateral
			var ray := PhysicsRayQueryParameters3D.create(start, start + ahead * 1.1, 1)
			ray.exclude = [actor.get_rid(), actor.opponent.get_rid()]
			if not space.intersect_ray(ray).is_empty():
				clear = false
				break
		if not clear: continue
		var point := actor.global_position + ahead * (1.1 + radius)
		var ground := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point - Vector3.UP * 2, 1)
		ground.exclude = [actor.get_rid(), actor.opponent.get_rid()]
		if space.intersect_ray(ground).is_empty(): continue
		return candidate * desired.length()
	return Vector2.ZERO

# A ten-beat phrase keeps perilous moves at 10-20%, with at least three
# ordinary attacks between warnings. Styles retain their own ordinary rhythm.
static func choose_attack(actor: Fighter) -> String:
	actor.ai_attack_step += 1
	var beat := (actor.ai_attack_step - 1) % 10
	if actor.ai_style == "hound": return "bite"
	if actor.ai_style == "rooster": return "peck"
	var basics: Array = ["light", "light_reverse", "cross_cut", "rising_cut", "double_cut", "retreat", "overhead_cut", "advancing"]
	match actor.ai_style:
		"novice": basics = ["light", "light_reverse", "cross_cut", "overhead_cut", "retreat", "rising_cut"]
		"sentinel", "colossus", "warden": basics = ["overhead_cut", "cross_cut", "heavy", "light_reverse", "rising_cut", "double_cut"]
		"scout", "shinobi", "illusion", "mist": basics = ["advancing", "light_reverse", "double_cut", "retreat", "rising_cut", "cross_cut"]
		"father", "oath": basics = ["cross_cut", "double_cut", "overhead_cut", "retreat", "rising_cut", "advancing"]
	if actor.ai_style != "novice" and (beat == 4 or beat == 9 and actor.ai_style in BOSSES):
		var specials: Array = ["thrust", "sweep"]
		match actor.ai_style:
			"colossus": specials = ["grab", "sweep"]
			"shinobi", "illusion", "dragon": specials = ["spin", "thrust"]
			"mist", "guardian": specials = ["sweep", "thrust"]
		var special_index := int((actor.ai_attack_step - 1) / 5) % specials.size()
		return specials[special_index]
	return basics[(actor.ai_attack_step - 1) % basics.size()]
