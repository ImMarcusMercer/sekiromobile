extends RefCounted

var owner_ref: WeakRef
var sequence: BossMoveSequence:
	get: return owner_ref.get_ref() as BossMoveSequence
var actor: Fighter
var definition: Dictionary
var steps: Array
var clock := 0.0
var index := 0
var branched := false
var close_branch := false
var duration := 0.0
var start_basis := Basis.IDENTITY
var jumped := false

func begin(owner_sequence: BossMoveSequence, data: Dictionary) -> bool:
	owner_ref = weakref(owner_sequence)
	actor = sequence.actor
	definition = data.duplicate(true)
	steps = definition.steps
	duration = definition.duration
	start_basis = actor.visual.global_basis.orthonormalized()
	actor.velocity.x = 0
	actor.velocity.z = 0
	preload("res://scripts/oath_equipment.gd").ensure(actor)
	preload("res://scripts/oath_animations.gd").install(actor)
	actor.named_move_announced.emit(str(definition.get("tell_label",definition.name)).to_upper())
	if definition.has("storm_impact") and BossMovesets.encounter_phase(actor)==3:
		steps[0].impact = definition.storm_impact
		steps[0].tell = definition.storm_impact
		steps[0].storm = true
		steps[0].pose = "storm_lightning"
		duration = 2.75
		actor.journal.record("oath_storm_tier", {"tier":"L"})
		actor.get_node("OathEquipment").set_electric(true)
	launch()
	if definition.has("sheathed_until"):
		actor.get_node("OathEquipment").select_weapon("sheathed")
		CombatEffects.weapon_glint(actor.presentation_weapon())
		CombatAudio.play("thrust",-12,.65)
	return true

func launch() -> void:
	var step: Dictionary = steps[index]
	var authored_clip := actor.anim_player.get_animation(clip_name())
	assert(authored_clip != null,"Missing authored Oath clip")
	assert(absf(float(authored_clip.get_meta("impact_time",-1))-(float(step.impact)-float(step.at)))<.001,"Oath clip marker drifted from the authoritative contact clock")
	var equipment = actor.get_node("OathEquipment")
	equipment.select_weapon(step.get("weapon","sword"))
	if step.has("effect"):
		if not is_instance_valid(sequence.effects):
			sequence.effects = BossMoveEffects.new()
			sequence.effects.actor = actor
			actor.add_child(sequence.effects)
		var event := step.duplicate(true)
		event.tell = maxf(.01,float(step.impact)-clock)
		sequence.effects.begin(event)
		actor.attack_left = maxf(actor.attack_left, float(step.impact)-clock+.05)
		actor.anim_player.play(clip_name(), .06)
	else:
		# Only end the previous strike's recovery, never a pending contact.
		actor.attack_left = 0.0
		actor.start_attack(step.attack, -1.0, {"startup":maxf(.001,float(step.impact)-clock),
			"recovery":float(step.get("strike_recovery",.01)),"clip":clip_name(),
			"weapon":step.get("weapon","sword"),"pose":step.pose})
		CombatEffects.weapon_glint(actor.presentation_weapon())
		CombatAudio.play("thrust" if step.pose in ["draw","thrust"] else "slash",-14,.7)
		if not CombatRules.warning_type(step.attack).is_empty():
			if not is_instance_valid(sequence.effects):
				sequence.effects = BossMoveEffects.new()
				sequence.effects.actor = actor
				actor.add_child(sequence.effects)
			sequence.effects.show_melee_tell(step.attack)
	actor.journal.record("move_step", {"move":sequence.active_id,"index":index,"attack":step.get("attack",step.get("effect","")),"serial":actor.attack_serial,"at":clock,"impact":step.impact,"weapon":step.get("weapon","sword")})
	index += 1
	sequence.next_step = index

func clip_name() -> String:
	var suffix := "_storm" if steps[index].get("storm",false) else ("_close" if close_branch else "")
	return "oath/" + sequence.active_id + suffix + "_" + str(index)

func step(delta: float) -> bool:
	clock += delta
	actor.move_axis = Vector2.ZERO
	var equipment = actor.get_node("OathEquipment")
	if definition.has("sheathed_until") and clock < float(definition.sheathed_until): equipment.select_weapon("sheathed")
	elif equipment.mode == "sheathed": equipment.select_weapon("sword")
	if definition.has("branch") and not branched and clock >= float(definition.branch.at):
		branched = true
		close_branch = actor.global_position.distance_to(actor.opponent.global_position) <= float(definition.branch.distance)
		actor.journal.record("oath_branch", {"close":close_branch,"at":clock})
		if close_branch:
			actor.named_move_announced.emit("CHARGE CANCELED / HILT, THEN LOW SWEEP")
			actor.attack_left = 0
			actor.attack_done = true
			actor.followup_left = 0
			steps = definition.branch.steps
			duration = definition.branch.duration
			definition.sheathed_until = definition.branch.sheathed_until
			definition.motion = []
			index = 0
	if index < steps.size() and clock + .00001 >= float(steps[index].at):
		# A strike that has not resolved must never be truncated by frame skips.
		if actor.attack_done: launch()
	apply_motion(delta)
	if clock >= duration and actor.attack_done:
		actor.journal.record("move_recovery", {"move":sequence.active_id,"duration":duration})
		sequence.cancel("finished")
	return true

func apply_motion(delta: float) -> void:
	var pose: String = steps[maxi(0,index-1)].pose
	var storm := pose in ["lightning","storm_lightning"]
	if not jumped and pose in ["leap","lightning","storm_lightning"] and clock >= (.18 if storm else .45):
		jumped = true
		if actor.is_on_floor(): actor.velocity.y = 7.0 if storm else 5.8
	actor.oath_hovering = storm and jumped and clock>=.50 and clock<1.95 and not actor.is_on_floor()
	for motion in definition.get("motion", []):
		var interval: float = maxf(0,minf(clock,float(motion.to))-maxf(clock-delta,float(motion.from)))
		if interval <= 0: continue
		if not motion.has("committed_basis"): motion["committed_basis"] = actor.visual.global_basis.orthonormalized()
		var velocity: Vector3 = motion.committed_basis * Vector3(float(motion.get("right",0)),0,-float(motion.get("forward",0))) / (float(motion.to)-float(motion.from))
		var displacement := velocity * interval
		var destination := actor.global_position + displacement
		if destination.distance_to(actor.opponent.global_position) < 1.0: continue
		var ground := PhysicsRayQueryParameters3D.create(destination+Vector3.UP,destination-Vector3.UP*2,1,[actor.get_rid(),actor.opponent.get_rid()])
		if actor.get_world_3d().direct_space_state.intersect_ray(ground).is_empty(): continue
		actor.move_and_collide(displacement)

func cancel() -> void:
	actor.oath_hovering = false
	actor.boss_strike_profile.clear()
	actor.hit_serial = actor.attack_serial
	actor.attack_done = true
	actor.attack_left = 0
	actor.attack_impact_left = 0
	actor.followup_left = 0
	if actor.has_node("OathEquipment"):
		actor.get_node("OathEquipment").set_electric(false)
		actor.get_node("OathEquipment").select_weapon("polearm" if BossMovesets.phase(actor)==2 else "sword")
