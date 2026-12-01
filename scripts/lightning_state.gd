class_name LightningState
extends RefCounted

# Authoritative state; visual nodes never apply damage. No new input/RPC verb.
const TUNING := {"hp_min":550.0,"hp_max":650.0,"posture":120.0,"shock_seconds":3.0,"return_hp":650.0,"return_posture":300.0,"boss_shock_seconds":2.0,"cooldown":7.5}
var actor: Fighter
var charged := false
var shock_left := 0.0
var source: WeakRef
var stored := {}
var caught_serial := -1
var aura: MeshInstance3D

static func roll_damage(rng: RandomNumberGenerator) -> Dictionary:
	return {"hp":rng.randf_range(TUNING.hp_min,TUNING.hp_max),"posture":TUNING.posture}

func reset() -> void:
	charged = false; shock_left = 0; source = null; stored.clear(); caught_serial = -1
	if is_instance_valid(aura): aura.queue_free()
	aura = null

func receive(damage: Dictionary,attacker: Fighter) -> String:
	if charged: return "LIGHTNING CAUGHT" # One stored strike, not stacked damage.
	# Accept the actual airborne state through descent, including the last frame
	# before contact. A newly spawned body with no floor result is not a jump.
	var airborne := not actor.is_on_floor() and (actor.was_airborne or actor.velocity.y>0)
	if actor.is_player and airborne and actor.prone_left<=0 and not actor.prone_waiting and shock_left<=0:
		install()
		actor.clear_actions(); actor.end_guard(); actor.stagger_left = 0; actor.reaction_left = 0
		actor.combat_quiet_time = 0; actor.recovery_wait = CombatRules.POSTURE_DELAY
		if actor.posture>=actor.max_posture: actor.posture_reset_pending = true
		charged = true; stored = damage.duplicate(true); source = weakref(attacker); caught_serial = attacker.attack_serial
		actor.anim_player.play("lightning/caught",.04)
		aura = CombatEffects.reference_storm_charge(actor.visual,4.0)
		actor.item_feedback.emit("LIGHTNING / ATTACK BEFORE LANDING")
		actor.journal.record("lightning_caught",{"serial":caught_serial,"height":actor.global_position.y})
		return "LIGHTNING CAUGHT"
	shock(damage,attacker,float(TUNING.shock_seconds))
	return "HIT"

func try_return() -> bool:
	if not charged: return false
	if actor.is_on_floor(): fail_landing(); return true
	if actor.combat_locked or actor.hearts<=0: reset(); return false
	var caster := source.get_ref() as Fighter if source!=null else null
	var serial := caught_serial
	reset(); actor.clear_actions(); actor.end_guard(); actor.reaction_left = 0
	actor.attack_kind = "lightning_return"; actor.attack_serial += 1; actor.attack_done = true; actor.attack_left = .38
	actor.anim_player.play("lightning/return",.025)
	actor.journal.record("lightning_return",{"source_serial":serial})
	if is_instance_valid(caster) and caster.hearts>0 and not caster.combat_locked and caster.phase_transition_left<=0:
		var from := actor.global_position+Vector3.UP*1.6
		var to := caster.global_position+Vector3.UP*1.5
		var ray := PhysicsRayQueryParameters3D.create(from,to,1,[actor.get_rid(),caster.get_rid()])
		var wall := actor.get_world_3d().direct_space_state.intersect_ray(ray)
		CombatEffects.lightning_link(actor.get_parent(),from,to if wall.is_empty() else wall.position)
		if wall.is_empty() and from.distance_to(to)<=20:
			caster.lightning.shock({"hp":TUNING.return_hp,"posture":TUNING.return_posture},actor,float(TUNING.boss_shock_seconds))
			actor.struck.emit(caster,"LIGHTNING RETURN")
	actor.item_feedback.emit("LIGHTNING RETURN")
	return true

func fail_landing() -> void:
	if not charged: return
	var damage := stored.duplicate(true)
	var caster := source.get_ref() as Fighter if source!=null else null
	reset()
	actor.journal.record("lightning_landed_unreturned",{})
	shock(damage,caster,float(TUNING.shock_seconds))

func shock(damage: Dictionary,_attacker: Fighter,seconds: float) -> void:
	if actor.combat_locked or actor.hearts<=0 or actor.phase_transition_left>0: return
	reset(); actor.clear_actions(); actor.end_guard(); actor.stagger_left = 0
	var previous := actor.hp
	actor.hp = maxf(0,actor.hp-float(damage.hp))
	if actor.training_invulnerable: actor.hp = maxf(1,actor.hp)
	actor.posture = minf(actor.max_posture,actor.posture+float(damage.get("posture",0)))
	actor.combat_quiet_time = 0; actor.recovery_wait = CombatRules.POSTURE_DELAY
	if previous>actor.hp:
		actor.damage_received.emit(previous-actor.hp)
		actor.base_character.pose_driver.notify_hit("lightning",previous-actor.hp)
	CombatEffects.lightning_strike(actor.get_parent(),actor.global_position)
	CombatAudio.play("stagger",-3)
	actor.journal.record("lightning_shock",{"hp":previous-actor.hp,"seconds":seconds})
	if actor.hp<=0: actor.lose_heart(); return
	shock_left = seconds; actor.reaction_left = seconds
	install()
	actor.posture_reset_pending = actor.is_player and actor.posture>=actor.max_posture
	actor.anim_player.play("lightning/shock",.03)
	aura = CombatEffects.reference_storm_charge(actor.visual,seconds)
	actor.item_feedback.emit("SHOCKED")

func step(delta: float) -> bool:
	if actor.combat_locked or actor.hearts<=0:
		reset(); return false
	if shock_left<=0: return false
	shock_left = maxf(0,shock_left-delta)
	actor.reaction_left = shock_left; actor.stagger_left = 0
	actor.move_axis = Vector2.ZERO; actor.velocity.x = 0; actor.velocity.z = 0
	var was_airborne := actor.was_airborne or not actor.is_on_floor()
	actor.velocity.y -= 20*delta; actor.move_and_slide()
	actor.was_airborne = not actor.is_on_floor()
	if was_airborne and actor.is_on_floor():
		actor.landed.emit()
		CombatEffects.dash_dust(actor.get_parent(),actor.global_position)
	if shock_left<=0:
		if is_instance_valid(aura): aura.queue_free()
		aura = null
		if actor.is_player and actor.posture_reset_pending: actor.finish_posture_recovery()
		elif actor.posture>=actor.max_posture: actor.begin_stagger()
		else: actor.anim_player.play("idle",.1)
	return true

func install() -> void:
	if actor.anim_player.has_animation_library("lightning"): return
	var library := AnimationLibrary.new()
	for name_ in ["caught","return","shock"]:
		var clip := actor.anim_player.get_animation("idle").duplicate(true) as Animation
		clip.length = .38 if name_=="return" else (3.0 if name_=="shock" else .5)
		clip.loop_mode = Animation.LOOP_NONE
		if name_=="caught": clip.loop_mode = Animation.LOOP_LINEAR
		for path in ["UpperBody:rotation","UpperBody/RightArm:rotation","UpperBody/LeftArm:rotation","UpperBody/RightArm/SwordPivot:rotation"]:
			var track := clip.find_track(NodePath("EditableLowPolyVisual/"+path),Animation.TYPE_VALUE)
			if track<0: track = clip.add_track(Animation.TYPE_VALUE)
			clip.track_set_path(track,NodePath("EditableLowPolyVisual/"+path))
			while clip.track_get_key_count(track)>0: clip.track_remove_key(track,0)
			for beat in range(7):
				var at := clip.length*beat/6.0
				var twist := sin(float(beat)*2.4)*(.05 if name_=="shock" else .02)
				var value := Vector3(.10,twist,0)
				if "Arm:" in path: value = Vector3(-1.0+twist,0,-.18 if "Right" in path else .18)
				if "SwordPivot" in path: value = Vector3(-.5,0,-.3)
				if name_=="return": value = value.lerp(Vector3(.25,-.45,0) if path=="UpperBody:rotation" else Vector3(-1.7,.2,.4),smoothstep(.06,.20,at))
				clip.track_insert_key(track,at,value)
		library.add_animation(name_,clip)
	actor.anim_player.add_animation_library("lightning",library)
