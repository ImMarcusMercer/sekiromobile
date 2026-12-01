class_name CombatChoreography
extends RefCounted

# Exported original Blender control actions. Existing IK and native rest-space
# adapters remain the sole skeleton owners. These curves cannot apply damage.
const LIBRARY = preload("res://assets/characters/animations/combat_polish.tres")
static var enabled := true # Reversible presentation-only comparison/fallback.
const SIGNATURE := ["one_mind_hold","one_mind","one_mind_finish","mortal_draw","dragon_flash"]

static func sample(actor: Fighter, clip: String) -> Dictionary:
	if not enabled or actor.combat_locked or actor.prone_waiting or actor.roll_recovery_left > 0: return {}
	var reference := BossReferenceChoreography.sample(actor,clip)
	if not reference.is_empty(): return reference
	var name_ := clip.trim_prefix("arsenal/")
	var at := actor.anim_player.current_animation_position
	if actor.stomp_pose_left > 0:
		name_ = "stomp"; at = .35-actor.stomp_pose_left
	elif name_ == "dragon_flash_slash": name_ = "dragon_flash"
	elif name_.begins_with("named_"): name_ = name_.trim_prefix("named_")
	if name_ == "deflect": name_ = "parry"
	if name_ in ["idle","walk","guard_walk"] and (actor.guarding or actor.base_character.pose_driver.guard_blend > .001):
		name_ = "block"; at = 0.0
	# Keep authored Oath choreography and non-humanoid native animation intact.
	if clip.begins_with("oath/") or (not actor.is_player and actor.ai_style in ["twins","demon","colossus"]): return {}
	if not LIBRARY.has_animation(name_): return {}
	var animation := LIBRARY.get_animation(name_)
	if name_ not in SIGNATURE and name_ != "stomp":
		at = at/maxf(.001,actor.anim_player.current_animation_length)*animation.length
	var result := {"signature":name_ in SIGNATURE,"name":name_}
	for track in range(animation.get_track_count()):
		result[str(animation.track_get_path(track)).get_slice(":",1)] = channel_sample(animation,track,clampf(at,0,animation.length))
	return result

static func channel_sample(animation: Animation, track: int, at: float) -> Vector3:
	# The same bounded smoothstep used to bake the Blender review rig.
	# Cubic interpolation with uneven contact-key spacing can overshoot a
	# held stance by >40 degrees and drive elbows through the torso.
	for i in range(1,animation.track_get_key_count(track)):
		var end := animation.track_get_key_time(track,i)
		if at <= end:
			var start := animation.track_get_key_time(track,i-1)
			var a: Vector3 = animation.track_get_key_value(track,i-1)
			var b: Vector3 = animation.track_get_key_value(track,i)
			return a.lerp(b,smoothstep(start,end,at))
	return animation.track_get_key_value(track,animation.track_get_key_count(track)-1)
