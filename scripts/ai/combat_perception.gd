class_name CombatPerception
extends RefCounted

var samples: Array[Dictionary] = []
var attack_history: Array[String] = []
var attack_times: Array[float] = []
var seen_serial := -1
var sample_left := 0.0
var guard_duration := 0.0
var backward_dodges := 0
var healing_attempts := 0
var previous_heal := false
var previous_dash := false
var last_defended_at := -100.0
var counter_patterns := 0
var adaptation_until := 0.0
var adapted := false
var last_dash_end := -100.0

func observe(actor: Fighter, delta: float, delay: float) -> Dictionary:
	var target := actor.opponent
	while not attack_times.is_empty() and actor.journal.elapsed-attack_times[0]>3.0:
		attack_times.pop_front(); attack_history.pop_front()
	guard_duration = guard_duration + delta if target.guarding and target.attack_left <= 0 else 0.0
	if target.attack_serial != seen_serial and target.attack_left > 0:
		seen_serial = target.attack_serial
		attack_history.append(target.attack_kind)
		attack_times.append(actor.journal.elapsed)
		if attack_history.size() > 8: attack_history.pop_front(); attack_times.pop_front()
		if actor.journal.elapsed - last_defended_at < 0.7: counter_patterns = mini(4, counter_patterns + 1)
	if target.healing_left > 0 and not previous_heal: healing_attempts = mini(4, healing_attempts + 1)
	if target.dash_left > 0 and not previous_dash:
		var away := (target.global_position - actor.global_position).normalized()
		if target.dash_direction.dot(away) > 0.5: backward_dodges = mini(4, backward_dodges + 1)
	if previous_dash and target.dash_left <= 0: last_dash_end = actor.journal.elapsed
	previous_heal = target.healing_left > 0
	previous_dash = target.dash_left > 0
	if actor.journal.elapsed >= adaptation_until:
		adapted = backward_dodges >= 2 or healing_attempts >= 2 or counter_patterns >= 2
		adaptation_until = actor.journal.elapsed + 3.0
		backward_dodges = maxi(0, backward_dodges - 1)
		healing_attempts = maxi(0, healing_attempts - 1)
		counter_patterns = maxi(0, counter_patterns - 1)
	sample_left -= delta
	if samples.is_empty() or sample_left <= 0:
		sample_left = 0.05
		var offset := actor.global_position - target.global_position
		var sight := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*1.4,target.global_position+Vector3.UP*1.4,1,[actor.get_rid(),target.get_rid()])
		var visible := actor.get_world_3d().direct_space_state.intersect_ray(sight).is_empty()
		visible = visible and (offset.length_squared() < .01 or (-actor.visual.global_basis.z).dot(-offset.normalized()) > -.2)
		var facing := (-target.visual.global_basis.z).dot(offset.normalized()) if offset.length_squared() > 0.01 else 1.0
		var repeat_count := 0
		for kind in attack_history:
			if kind == target.attack_kind: repeat_count += 1
		var snapshot := {"at":actor.journal.elapsed,"serial":target.attack_serial,"kind":target.attack_kind,
			"direction":target.attack_direction,
			"distance":offset.length(),"attacking":target.attack_left > 0,"impact":target.attack_impact_left,
			"charging":target.light_pending and target.light_held,"art_preparing":target.art_preparing,
			"recovery":target.attack_done and target.attack_left > 0,"remaining":target.attack_left,
			"missed":target.attack_done and target.hit_serial != target.attack_serial,
			"guard":target.guarding,"guard_duration":guard_duration,"heal":target.healing_left > 0,
			"stagger":target.stagger_left > 0,"reaction":target.reaction_left,"dash":target.dash_left,
			"posture":target.posture / maxf(1.0,target.max_posture),"facing":facing,
			"predictable":repeat_count >= 3,"adapted":adapted,"failed_dodge":actor.journal.elapsed-last_dash_end < .35 and target.mikiri_left <= 0,
			"interrupted_art":target.reaction_left > 0 and target.attack_kind.begins_with("art_")}
		snapshot["visible"] = visible
		if not visible:
			for key in ["attacking","recovery","missed","guard","heal","stagger","predictable","failed_dodge","interrupted_art","charging","art_preparing"]: snapshot[key] = false
			snapshot.reaction = 0.0
		samples.append(snapshot)
		while samples.size() > 16: samples.pop_front()
	var result := {}
	for sample in samples:
		if sample.at <= actor.journal.elapsed - delay: result = sample
	return result

static func opening(observed: Dictionary) -> Dictionary:
	if observed.is_empty(): return {"severity":0,"reason":"unobserved"}
	if not observed.get("visible",true): return {"severity":0,"reason":"occluded"}
	if observed.stagger: return {"severity":3,"reason":"posture broken"}
	if observed.heal: return {"severity":2,"reason":"healing"}
	if observed.interrupted_art: return {"severity":2,"reason":"interrupted combat art"}
	if observed.failed_dodge: return {"severity":2,"reason":"exposed dodge recovery"}
	if float(observed.reaction) > 0.15: return {"severity":2,"reason":"interrupted recovery"}
	if observed.recovery and observed.missed and observed.kind in ["heavy", "overhead_cut", "art_descent"]: return {"severity":2,"reason":"missed heavy"}
	if observed.recovery: return {"severity":1,"reason":"attack recovery"}
	if observed.facing < -0.25: return {"severity":1,"reason":"facing away"}
	if observed.posture > 0.82: return {"severity":1,"reason":"posture pressure"}
	if observed.predictable: return {"severity":1,"reason":"repeated attack"}
	if not observed.guard and not observed.attacking and observed.dash <= 0: return {"severity":1,"reason":"lowered guard"}
	return {"severity":0,"reason":"none"}
