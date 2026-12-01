class_name CombatRecoveryAnimations
extends RefCounted

# Presentation-only control clips. Fighter owns recovery, knockback and damage.
static func install(actor: Fighter) -> void:
	var arsenal := actor.arsenal
	var length := CombatRules.BOSS_RECOVERY_DURATION
	arsenal.pose("boss_posture_channel",length,[Vector3(.03,-.08,0),Vector3(.12,-.14,0),Vector3(.08,-.12,0),Vector3.ZERO],[Vector3(-.8,0,-.2),Vector3(-1,0,-.25),Vector3(-1,0,-.25),Vector3(-.15,0,0)],[Vector3(-.8,0,.2),Vector3(-1,0,.25),Vector3(-1,0,.25),Vector3.ZERO],[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO],[0.0,.25,length-.2,length])
	arsenal.pose("boss_posture_brace",length,[Vector3(.04,0,0),Vector3(.22,0,0),Vector3(.20,0,0),Vector3.ZERO],[Vector3(-.6,0,-.4),Vector3(-.9,0,-.4),Vector3(-.9,0,-.4),Vector3.ZERO],[Vector3(-.6,0,.4),Vector3(-.9,0,.4),Vector3(-.9,0,.4),Vector3.ZERO],[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO],[0.0,.25,length-.2,length])
	var library := actor.anim_player.get_animation_library("arsenal")
	var orientations := {"front":Vector3(-PI*.49,0,0),"back":Vector3(PI*.49,0,0),"left":Vector3(0,0,PI*.49),"right":Vector3(0,0,-PI*.49)}
	for side: String in orientations:
		var euler: Vector3 = orientations[side]
		var fall := library.get_animation("prone").duplicate(true) as Animation
		fall.length = CombatRules.PERIL_FALL_DURATION
		# Retime the whole existing full-body fall, then author its actual plane.
		for track in range(fall.get_track_count()):
			var keys := []
			for i in range(fall.track_get_key_count(track)): keys.append([fall.track_get_key_time(track,i),fall.track_get_key_value(track,i)])
			for i in range(fall.track_get_key_count(track)-1,-1,-1): fall.track_remove_key(track,i)
			for key in keys: fall.track_insert_key(track,float(key[0])/PlayerArsenal.FALL_DURATION*fall.length,key[1])
		for component in ["x","z"]:
			var value: float = euler.x if component == "x" else euler.z
			actor.replace_pose_track(fall,":rotation:"+component,[[0.0,0.0],[.16,value*.10],[.42,value*.65],[.65,value],[fall.length,value]])
		actor.replace_pose_track(fall,":position:y",[[0.0,0.0],[.22,.12],[.52,.30],[fall.length,.23]])
		library.add_animation("peril_fall_"+side,fall)
		var hold := fall.duplicate(true) as Animation
		for track in range(hold.get_track_count()):
			var value = hold.track_get_key_value(track,hold.track_get_key_count(track)-1)
			for i in range(hold.track_get_key_count(track)-1,-1,-1): hold.track_remove_key(track,i)
			hold.track_insert_key(track,0.0,value); hold.track_insert_key(track,1.0,value)
		hold.length = 1; hold.loop_mode = Animation.LOOP_LINEAR
		library.add_animation("peril_hold_"+side,hold)
		for direction in ["left","right","forward","backward"]:
			var roll := library.get_animation("prone_roll_"+direction).duplicate(true) as Animation
			var sign_ := -1.0 if direction in ["left","backward"] else 1.0
			actor.replace_pose_track(roll,":rotation:x",[[0.0,euler.x],[.18,euler.x*.85],[.48,-PI*.40],[.72,-.65],[.95,0.0]])
			actor.replace_pose_track(roll,":rotation:z",[[0.0,euler.z],[.18,euler.z+sign_*PI*.65],[.45,euler.z+sign_*TAU],[.95,sign_*TAU]])
			library.add_animation("peril_roll_"+side+"_"+direction,roll)
