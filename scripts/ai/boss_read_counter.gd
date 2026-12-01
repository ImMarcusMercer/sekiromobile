class_name BossReadCounter
extends RefCounted

# Uses delayed, visible combat tells supplied by CombatPerception. No Input API.
var actor: Fighter
var state := "idle"
var until := 0.0
var next_read := 0.0
var vault_time := 0.0
var vault_start := Vector3.ZERO
var vault_end := Vector3.ZERO
var vault_heading := 0.0
var last_storm_serial := -1

func tick(observed: Dictionary) -> bool:
	if actor.hearts <= 0 or actor.combat_locked or actor.stagger_left > 0 or actor.phase_transition_left > 0:
		state = "idle"
		return false
	if state == "vault": return true
	if state == "recover":
		if actor.journal.elapsed < until:
			actor.move_axis = Vector2.ZERO
			return true
		state = "idle"
	if state == "armed":
		if actor.journal.elapsed < until and actor.reaction_left <= 0: return true
		state = "idle"
	if state == "storm_wait":
		actor.move_axis = Vector2.ZERO
		if actor.opponent.attack_serial != last_storm_serial or actor.opponent.attack_left <= 0:
			state = "idle"
			return false
		if actor.journal.elapsed < until: return true
		if not actor.journal.can_act(actor):
			state = "idle"
			return false
		var offset := actor.opponent.global_position-actor.global_position
		var side := EnemyBrain.steer(actor,Vector2(-offset.z,offset.x).normalized())
		if side.length() > .1 and actor.start_dash(side): actor.dash_direction *= .42
		state = "storm_guard"
		until = actor.journal.elapsed+PlayerArsenal.ONE_MIND_FINISH_END+.40
		actor.journal.record("oath_storm_dodge",{"serial":last_storm_serial})
		return true
	if state == "storm_guard":
		if actor.journal.elapsed >= until:
			state = "idle"
			return false
		actor.move_axis = Vector2.ZERO
		# Finish the compact sidestep after the draw, before the rapid-cut contacts.
		if actor.dash_left > 0 and actor.dash_left <= .10:
			actor.dash_left = 0
			actor.velocity.x = 0; actor.velocity.z = 0
		if actor.journal.can_act(actor): actor.begin_guard()
		return true
	if observed.is_empty() or not observed.get("visible",false) or not actor.journal.can_act(actor): return false
	if actor.journal.elapsed < next_read: return false
	if actor.ai_style == "father" and float(observed.distance) <= 4.0 and (observed.get("charging",false) or (observed.get("attacking",false) and SkillCatalog.is_thrust(str(observed.kind)) and float(observed.impact) > .10)):
		state = "armed"
		until = actor.journal.elapsed+.65
		next_read = actor.journal.elapsed+6.0
		actor.end_guard()
		actor.move_axis = Vector2.ZERO
		actor.mikiri_left = .65
		actor.anim_player.play("arsenal/read_stance",.06)
		actor.journal.record("father_thrust_read",{"sample_at":observed.at})
		return true
	if actor.ai_style == "oath" and observed.distance <= 5.0 and observed.kind == "art_one_mind" and observed.attacking and not observed.recovery and int(observed.serial) != last_storm_serial:
		last_storm_serial = int(observed.serial)
		next_read = actor.journal.elapsed+5.0
		state = "storm_wait"
		var remaining := float(observed.impact)-(actor.journal.elapsed-float(observed.at))
		until = actor.journal.elapsed+maxf(0,remaining-.09)
		actor.move_axis = Vector2.ZERO
		actor.anim_player.play("arsenal/read_stance",.06)
		actor.journal.record("oath_storm_read",{"sample_at":observed.at,"serial":observed.serial})
		return true
	return false

func confirm_mikiri(attacker: Fighter) -> void:
	if actor.ai_style != "father" or state != "armed" or attacker != actor.opponent: return
	actor.clear_actions()
	actor.reaction_left = 0
	attacker.mikiri_captor = actor
	attacker.stagger_left = 0
	if attacker.posture >= attacker.max_posture: attacker.posture_reset_pending = true
	attacker.facing_lock_left = PlayerArsenal.VAULT_DURATION+.60
	state = "vault"
	vault_time = 0
	vault_start = actor.global_position
	vault_heading = actor.visual.rotation.y
	vault_end = attacker.global_position+attacker.visual.global_basis.z.normalized()*1.30
	vault_end.y = attacker.global_position.y
	actor.anim_player.play("arsenal/father_vault",.025)
	actor.journal.record("father_vault_begin",{})

func advance_forced(delta: float) -> bool:
	if state == "storm_guard" and actor.dash_left > 0 and actor.dash_left <= .10:
		actor.dash_left = 0
		actor.velocity.x = 0; actor.velocity.z = 0
		if actor.journal.can_act(actor): actor.begin_guard()
	if state != "vault": return false
	if actor.hearts <= 0 or actor.combat_locked or actor.stagger_left > 0 or actor.reaction_left > 0:
		state = "idle"
		return false
	vault_time += delta
	var t := clampf(vault_time/PlayerArsenal.VAULT_DURATION,0,1)
	# Gain enough real capsule clearance before traversing over the victim;
	# descend only once fully behind them. Do not bypass collision queries.
	var crossing := smoothstep(.34,.66,t)
	var destination := vault_start.lerp(vault_end,crossing)
	var airborne := clampf((t-.10)/.80,0,1)
	var lift := sin(airborne*PI)*2.90
	destination.y += lift
	var facing := vault_end-actor.opponent.global_position
	actor.visual.rotation.y = lerp_angle(vault_heading,atan2(facing.x,facing.z),smoothstep(.40,.90,t))
	var collision := actor.move_and_collide(destination-actor.global_position)
	actor.velocity = Vector3.ZERO
	actor.move_axis = Vector2.ZERO
	if collision != null and not ((t < .15 or t > .85) and collision.get_normal().y > .6):
		state = "idle"
		actor.reaction_left = .30
		actor.journal.record("father_vault_obstructed",{"normal":collision.get_normal(),"at":actor.global_position,"t":t})
		return true
	if t < 1: return true
	state = "idle"
	var target := actor.opponent
	if not is_instance_valid(target) or target.hearts <= 0: return true
	var to_actor := actor.global_position-target.global_position
	if to_actor.length() > 2.0 or (-target.visual.global_basis.z).dot(to_actor.normalized()) > -.25:
		actor.reaction_left = .30
		actor.journal.record("father_backstab_evaded",{})
		return true
	actor.visual.rotation.y = atan2(to_actor.x,to_actor.z)
	var profile := CombatRules.attack_profile("father_backstab")
	actor.start_attack("father_backstab",-1,{"weapon_attack":true,"startup":profile.startup,"recovery":profile.recovery,"profile":profile,"clip":"arsenal/father_backstab"})
	actor.journal.record("father_backstab_commit",{})
	return true

func on_backstab_hit() -> void:
	state = "recover"
	until = actor.journal.elapsed+2.7
