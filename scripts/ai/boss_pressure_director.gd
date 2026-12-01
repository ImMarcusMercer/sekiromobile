class_name BossPressureDirector
extends RefCounted

# Deliberate spacing for these two encounters only. Uses delayed visible actions;
# never reads player commands or applies a strike. Fighter retains collision.
const TUNING := {"exit_seconds":.52,"exit_cooldown":4.5,"healthy_recovery":2.2,"injured_recovery":.65}
var actor: Fighter
var exit_until := -1.0
var exit_ready := -1.0
var exit_pending := false
var lane := 1.0
var exchanges := 0
var motion_serial := -1
var motion_clock := 0.0
var motion_startup := 0.0
var motion_basis := Basis.IDENTITY

static func applies(fighter: Fighter) -> bool:
	return not fighter.is_player and fighter.ai_style in ["father","oath"]

static func recovery_multiplier(fighter: Fighter) -> float:
	if not applies(fighter): return 1.0
	var vitality := clampf(fighter.hp/fighter.health_cap(),0,1)
	return lerpf(float(TUNING.injured_recovery),float(TUNING.healthy_recovery),smoothstep(.25,1.0,vitality))

func after_attack() -> void:
	exchanges += 1
	if exchanges%2==0 and actor.journal.elapsed>=exit_ready:
		exit_pending = true
		lane = -lane

func reposition(seen: Dictionary,offset: Vector3) -> bool:
	var now := actor.journal.elapsed
	# Actual guard/deflection, real recovery and read-counter locks win first.
	if exit_pending:
		exit_pending = false
		if offset.length()>4.5: return false
		exit_until = now+float(TUNING.exit_seconds)
		exit_ready = now+float(TUNING.exit_cooldown)
		actor.journal.record("boss_spacing_exit",{"lane":lane,"style":actor.ai_style})
	if now>=exit_until: return false
	if bool(seen.get("attacking",false)) and seen.get("kind","") in ["sweep","grab","lightning"]:
		exit_until = -1
		return false
	var forward := Vector2(offset.x,offset.z).normalized()
	var side := Vector2(-forward.y,forward.x)*lane
	actor.move_axis = EnemyBrain.steer(actor,-forward*.62+side*.28)
	var raised := not actor.guarding
	actor.begin_guard()
	if raised: actor.deflect_left = 0 # Moving guard is not a free perfect parry.
	return actor.move_axis.length_squared()>.001

func footwork(offset: Vector3,distance: float) -> Vector2:
	var forward := Vector2(offset.x,offset.z).normalized()
	var side := Vector2(-forward.y,forward.x)*lane
	var polearm := actor.ai_style=="oath" and BossMovesets.phase(actor)==2
	var preferred := 3.45 if polearm else (2.95 if actor.ai_style=="father" else 2.5)
	var incoming := not actor.enemy_ai.observed.is_empty() and bool(actor.enemy_ai.observed.get("attacking",false))
	var closing := clampf((distance-preferred)*.9,-.65,.9)
	# Approach obliquely from range, settle when in measure. No timed sine orbit.
	var lateral := .32 if distance>preferred+.5 else (.20 if incoming else .08)
	if distance>7: lateral = .12
	return (forward*closing+side*lateral).limit_length(.85)

func advance(offset: Vector3) -> Vector2:
	var forward := Vector2(offset.x,offset.z).normalized()
	return EnemyBrain.steer(actor,(forward*.85+Vector2(-forward.y,forward.x)*lane*.18).limit_length(.88))

static func waiting_entry(fighter: Fighter,offset: Vector3,special: bool) -> Vector2:
	# An unavailable close-range volley/thrust must back out to its legal entry
	# distance, not wait forever inside its minimum range or consume new tickets.
	var forward := Vector2(offset.x,offset.z).normalized()
	var measure := 2.8 if special and BossMovesets.phase(fighter)==2 else 3.2
	return EnemyBrain.steer(fighter,forward*clampf((offset.length()-measure)*.85,-.65,.75))

func step_motion(delta: float) -> void:
	# Oath sequences already have an authoritative motion track. Dusk's ordinary
	# sword phrases get a committed step, not an extra velocity or damage source.
	if actor.ai_style!="father" or actor.attack_left<=0 or actor.attack_done or actor.scripted_effect_active: return
	if actor.weapon_controller!=null and actor.weapon_controller.owns_contact(): return
	if actor.attack_kind not in ["light","light_reverse","cross_cut","rising_cut","double_cut","overhead_cut","heavy","advancing","retreat"]: return
	if motion_serial!=actor.attack_serial:
		motion_serial = actor.attack_serial
		motion_clock = 0
		motion_startup = maxf(.01,actor.attack_impact_left)
		motion_basis = actor.visual.global_basis.orthonormalized()
	var previous := motion_clock
	motion_clock += delta
	var from := motion_startup*.30
	var to := motion_startup*.88
	var amount := smoothstep(from,to,motion_clock)-smoothstep(from,to,previous)
	var forward := .55 if actor.attack_kind in ["advancing","overhead_cut","heavy"] else .24
	if actor.attack_kind=="retreat": forward = -.85
	var side := -.18 if actor.attack_kind in ["light_reverse","rising_cut","retreat"] else .12
	var displacement := motion_basis*Vector3(side,0,-forward)*amount
	if displacement.length_squared()<.000001: return
	var next := actor.global_position+displacement
	if next.distance_to(actor.opponent.global_position)<1.25: return
	var ground := PhysicsRayQueryParameters3D.create(next+Vector3.UP,next-Vector3.UP*2,1,[actor.get_rid(),actor.opponent.get_rid()])
	if actor.get_world_3d().direct_space_state.intersect_ray(ground).is_empty(): return
	actor.move_and_collide(displacement)
	actor.velocity.x = 0; actor.velocity.z = 0
