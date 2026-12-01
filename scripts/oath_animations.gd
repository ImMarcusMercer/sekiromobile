extends RefCounted

const OUTPUT := "res://assets/characters/animations/oath_choreography.tres"
const ACTOR_TO_WORLD := 1.15*1.1 # Fighter scale * existing campaign boss visual scale.
const READY := [Vector3(-.25,0,-.12),Vector3(-.12,0,0),Vector3.ZERO,Vector3(0,1,0)]
const WEAPON_READY := [Vector3(.25,1.65,-.35),Vector3(-.78,0,0)]
# Position and orientation of the actual palm/blade frame in actor space.
# +Y is blade direction: -PI/2 pitch points straight ahead (-Z).
const WEAPON := {
	"diagonal":[Vector3(.45,1.95,-.15),Vector3(-.5,-.6,-.35),Vector3(.1,1.65,-.65),Vector3(-1.77,.10,0)],
	"reverse":[Vector3(-.35,1.5,-.4),Vector3(-1.5,.8,.2),Vector3(.18,1.75,-.50),Vector3(-1.50,-.12,0)],
	"overhead":[Vector3(.1,2.1,-.05),Vector3(.15,0,0),Vector3(.10,1.7,-.6),Vector3(-1.95,0,0)],
	"broad":[Vector3(.35,1.65,-.2),Vector3(-1.57,-1.15,0),Vector3(.12,1.60,-.65),Vector3(-1.57,.08,0)],
	"rising":[Vector3(.25,1.2,-.4),Vector3(-2.05,-.6,0),Vector3(.1,1.65,-.6),Vector3(-1.33,0,0)],
	"thrust":[Vector3(.25,1.5,-.15),Vector3(-1.57,0,0),Vector3(.12,1.57,-.67),Vector3(-1.57,0,0)],
	"draw":[Vector3(-.20,1.1,-.2),Vector3(-1.5,.8,0),Vector3(.1,1.75,-.50),Vector3(-1.57,.1,0)],
	"palm":[Vector3(.3,1.4,-.2),Vector3(-.8,0,0),Vector3(.2,1.5,-.7),Vector3(-.8,0,0)],
	"low_sweep":[Vector3(.3,.8,-.2),Vector3(-1.57,-1.1,0),Vector3(.1,1.15,-.5),Vector3(-2.15,.1,0)],
	"wind":[Vector3(0,2.05,-.05),Vector3(.15,0,0),Vector3(.1,1.7,-.6),Vector3(-1.9,0,0)],
	"volley":[Vector3(.3,1.75,-.55),Vector3(-1.57,0,0),Vector3(.3,1.75,-.55),Vector3(-1.57,0,0)],
	"lightning":[Vector3(.1,2.0,-.1),Vector3(.20,0,0),Vector3(.10,1.7,-.6),Vector3(-1.9,0,0)],
	"storm_lightning":[Vector3(.15,2.05,.05),Vector3(.35,-.15,0),Vector3(.1,1.7,-.6),Vector3(-1.9,.1,0)],
	"leap":[Vector3(.1,2.0,-.1),Vector3(.10,0,0),Vector3(.1,1.65,-.6),Vector3(-1.93,0,0)]
}
# Sword rotation, right arm, torso, weight/height. Explicit editable pose keys.
const POSES := {
	"diagonal":[[Vector3(.55,.1,-.5),Vector3(-.85,-.25,-.5),Vector3(-.10,-.45,-.05),Vector3(0,.94,.06)],[Vector3(-1.65,-.4,.55),Vector3(-.8,.65,.3),Vector3(.16,.5,.05),Vector3(0,.96,-.13)]],
	"reverse":[[Vector3(-1.25,.1,.6),Vector3(-.65,.5,.15),Vector3(.05,.4,.03),Vector3(0,.96,-.04)],[Vector3(.15,-.3,-.7),Vector3(-.75,-.4,-.3),Vector3(.12,-.45,-.03),Vector3(0,.95,-.12)]],
	"overhead":[[Vector3(.5,0,-.12),Vector3(-1.65,-.15,-.25),Vector3(-.13,-.12,-.03),Vector3(0,.91,.08)],[Vector3(-1.7,0,.08),Vector3(-.75,.15,.12),Vector3(.26,.1,.02),Vector3(0,.90,-.19)]],
	"broad":[[Vector3(.25,-.7,-.75),Vector3(-.45,-.3,-.6),Vector3(-.05,-.62,-.05),Vector3(0,.88,.02)],[Vector3(-1.5,.5,.95),Vector3(-.65,.5,.2),Vector3(.1,.65,.06),Vector3(0,.91,-.10)]],
	"rising":[[Vector3(-1.8,-.2,.3),Vector3(-.5,.25,.2),Vector3(.16,.3,.03),Vector3(0,.86,.04)],[Vector3(.4,.3,-.4),Vector3(-1.4,-.2,-.2),Vector3(-.12,-.3,-.04),Vector3(0,1.02,-.10)]],
	"thrust":[[Vector3(-1.2,0,-.10),Vector3(-.35,-.2,-.1),Vector3(-.05,-.32,-.03),Vector3(0,.89,.08)],[Vector3(-1.55,0,-.08),Vector3(-.8,0,-.1),Vector3(.16,.15,.02),Vector3(0,.93,-.22)]],
	"draw":[[Vector3(-.6,0,.65),Vector3(-.4,-.3,.15),Vector3(.1,-.25,.05),Vector3(0,.83,.08)],[Vector3(-1.2,.3,-.9),Vector3(-.75,-.2,-.45),Vector3(.16,-.5,-.03),Vector3(0,.93,-.18)]],
	"palm":[[Vector3(-.45,0,-.2),Vector3(-.3,-.1,.1),Vector3(-.05,-.2,0),Vector3(0,.93,.02)],[Vector3(-.45,0,-.2),Vector3(-.7,0,-.2),Vector3(.16,.2,0),Vector3(0,.91,-.15)]],
	"low_sweep":[[Vector3(-1.4,-.5,-.7),Vector3(-.25,-.2,-.6),Vector3(.18,-.65,-.10),Vector3(0,.67,.05)],[Vector3(-1.5,.5,1),Vector3(-.35,.6,.2),Vector3(.2,.7,.12),Vector3(0,.71,-.09)]],
	"wind":[[Vector3(.48,0,-.1),Vector3(-1.65,0,-.2),Vector3(-.13,-.12,0),Vector3(0,.90,.06)],[Vector3(-1.7,0,0),Vector3(-.8,0,.1),Vector3(.25,.12,0),Vector3(0,.91,-.14)]],
	"volley":[[Vector3(-.75,0,.4),Vector3(-.5,0,-.2),Vector3(-.04,-.2,0),Vector3(0,.91,0)],[Vector3(-.95,0,.45),Vector3(-.6,0,-.2),Vector3(.06,-.1,0),Vector3(0,.93,.02)]],
	"lightning":[[Vector3(.15,0,-.25),Vector3(-1.6,0,-.15),Vector3(-.18,-.2,-.03),Vector3(0,1.08,.05)],[Vector3(-1.55,-.3,.45),Vector3(-.7,.3,.15),Vector3(.28,.35,.06),Vector3(0,.81,-.15)]],
	"storm_lightning":[[Vector3(.22,-.1,-.25),Vector3(-1.75,0,-.15),Vector3(-.30,-.25,-.06),Vector3(0,1.04,.09)],[Vector3(-1.65,-.45,.55),Vector3(-.75,.35,.15),Vector3(.30,.40,.07),Vector3(0,.78,-.18)]],
	"leap":[[Vector3(.5,0,-.12),Vector3(-1.65,-.15,-.25),Vector3(-.13,0,0),Vector3(0,.77,.1)],[Vector3(-1.7,0,.08),Vector3(-.75,.15,.12),Vector3(.26,.1,.02),Vector3(0,.86,-.16)]]
}

static func install(actor: Fighter) -> void:
	if actor.anim_player.has_animation_library("oath"): return
	var library := load(OUTPUT) as AnimationLibrary if ResourceLoader.exists(OUTPUT) else build()
	actor.anim_player.add_animation_library("oath", library)

static func track(animation: Animation, path: String, keys: Array) -> void:
	var index := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(index, NodePath("EditableLowPolyVisual/"+path))
	animation.track_set_interpolation_type(index,Animation.INTERPOLATION_LINEAR)
	for key in keys: animation.track_insert_key(index,key[0],key[1])

static func make_clip(step: Dictionary, previous: Array, duration: float, previous_weapon: Array = WEAPON_READY, previous_feet: Dictionary = {}) -> Animation:
	var animation := Animation.new()
	var impact: float = float(step.impact)-float(step.at)
	var coil_time := float(step.get("hold_from",float(step.at)+impact*.30))-float(step.at)
	var release_time := float(step.get("hold_until",float(step.at)+impact*.82))-float(step.at)
	animation.length = maxf(impact+.01,duration)
	animation.set_meta("impact_time", impact)
	animation.set_meta("weapon", step.get("weapon","sword"))
	animation.set_meta("attack",step.get("attack","wind_bolt"))
	animation.set_meta("pose",step.pose)
	var poses: Array = POSES[step.pose]
	var weapon: Array = WEAPON[step.pose]
	if step.pose != "volley": track(animation,"OathWeaponControl:position",[[0,previous_weapon[0]],[coil_time,weapon[0]],[release_time,weapon[0]],[impact,weapon[2]],[animation.length,weapon[2]]])
	track(animation,"OathWeaponControl:rotation",[[0,previous_weapon[1]],[coil_time,weapon[1]],[release_time,weapon[1]],[impact,weapon[3]],[animation.length,weapon[3]]])
	var paths := ["UpperBody/RightArm/SwordPivot:rotation","UpperBody/RightArm:rotation","UpperBody:rotation","UpperBody:position"]
	for i in range(paths.size()):
		if step.pose == "volley" and i == 2: continue
		track(animation,paths[i],[[0,previous[i]],[coil_time,poses[0][i]],[release_time,poses[0][i]],[impact,poses[1][i]],[animation.length,poses[1][i].lerp(READY[i],.45)]])
	track(animation,"UpperBody/RightArm/SwordPivot:position",[[0,Vector3(.01,-.17,-.05)],[impact*.82,Vector3(.01,-.17,-.05)],[impact,Vector3(.01,-.17,-.45 if step.pose=="thrust" else -.05)],[animation.length,Vector3(.01,-.17,-.05)]])
	track(animation,"UpperBody/LeftArm:rotation",[[0,Vector3.ZERO],[impact*.6,Vector3(-.7,.1,.3)],[impact,Vector3(-.8,-.2,.3)],[animation.length,Vector3.ZERO]])
	for side in [-1.0,1.0]:
		var foot := "Left" if side < 0 else "Right"
		var base := Vector3(side*.22,.1,-.09)
		var initial: Vector3 = previous_feet.get(foot,base)
		var ending := base
		var keys := [[0,initial]]
		if initial.distance_to(base) > .01:
			keys.append([impact*.30,initial+Vector3.UP*.13])
			keys.append([impact*.75,base])
		for motion in step.get("motion",[]):
			var from := maxf(0,float(motion.from)-float(step.at))
			var to := minf(animation.length,float(motion.to)-float(step.at))
			if to <= from or from > animation.length: continue
			var shift := Vector3(float(motion.get("right",0)),0,-float(motion.get("forward",0)))/ACTOR_TO_WORLD
			var lead := "Right" if float(motion.get("right",motion.get("forward",0)))>=0 else "Left"
			keys.append([from,base])
			if foot == lead:
				keys.append([(from+to)*.5,base+Vector3.UP*.16])
				keys.append([to,base])
			else:
				ending = base-shift
				keys.append([to,ending])
		keys.append([animation.length,ending])
		animation.set_meta("foot_pose_"+foot,ending)
		track(animation,foot+"Boot:position",keys)
	if step.pose == "volley":
		# Five separately authored firing/recoil beats match the five shot events.
		var keys := [[0,Vector3(-.04,-.2,0)]]
		var recoil := [[0,weapon[0]]]
		for shot in range(5):
			var at := impact+shot*.17
			keys.append([at,Vector3(.08,-.16,0)])
			keys.append([at+.07,Vector3(-.04,-.2,0)])
			recoil.append([at,weapon[0]+Vector3(0,.02,.05)])
			recoil.append([at+.07,weapon[0]])
		track(animation,"UpperBody:rotation",keys)
		track(animation,"OathWeaponControl:position",recoil)
	var marker := animation.add_track(Animation.TYPE_METHOD)
	animation.track_set_path(marker,NodePath("."))
	animation.track_insert_key(marker,impact,{"method":&"oath_animation_marker","args":[]})
	if step.pose == "volley":
		for shot in range(1,5): animation.track_insert_key(marker,impact+shot*.17,{"method":&"oath_animation_marker","args":[]})
	return animation

static func build() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	var definitions := OathMoveData.definitions()
	for id in definitions:
		var data: Dictionary = definitions[id]
		for branch in [false,true]:
			if branch and not data.has("branch"): continue
			var steps: Array = data.branch.steps if branch else data.steps
			var previous: Array = READY
			var previous_weapon: Array = WEAPON_READY
			var previous_feet := {}
			for index in range(steps.size()):
				var step: Dictionary = steps[index].duplicate(true)
				step.motion = [] if branch else data.get("motion",[])
				var duration := float(step.impact)-float(step.at)+float(step.get("strike_recovery",.01))
				if index < steps.size()-1: duration = maxf(duration,float(steps[index+1].at)-float(step.at))
				if index == steps.size()-1: duration = float(data.branch.duration if branch else data.duration)-float(step.at)
				var clip := make_clip(step,previous,duration,previous_weapon,previous_feet)
				clip.set_meta("phase",int(data.phase))
				if step.pose == "draw": clip.set_meta("sheathed_until",1.60 if branch else float(data.get("sheathed_until",0)))
				library.add_animation(id+("_close" if branch else "")+"_"+str(index),clip)
				previous = POSES[step.pose][1]
				previous_weapon = [WEAPON[step.pose][2],WEAPON[step.pose][3]]
				for foot in ["Left","Right"]: previous_feet[foot] = clip.get_meta("foot_pose_"+foot)
		if data.has("storm_impact"):
			var storm: Dictionary = data.steps[0].duplicate(true)
			storm.impact = data.storm_impact
			storm.pose = "storm_lightning"
			library.add_animation(id+"_storm_0",make_clip(storm,READY,2.75))
			library.get_animation(id+"_storm_0").set_meta("phase",2)
	var equip := make_clip({"at":0.0,"impact":.8,"pose":"lightning","weapon":"polearm"},READY,1.75)
	for index in range(equip.get_track_count()-1,-1,-1):
		if "OathWeaponControl" in str(equip.track_get_path(index)): equip.remove_track(index)
	track(equip,"OathWeaponControl:position",[[0,Vector3(.25,1.65,-.35)],[.3,Vector3(-.1,1.0,-.1)],[.65,Vector3(.25,1.8,.28)],[.8,Vector3(.2,1.85,.25)],[1.3,Vector3(.25,1.65,-.35)],[1.75,Vector3(.25,1.65,-.35)]])
	track(equip,"OathWeaponControl:rotation",[[0,Vector3(-.78,0,0)],[.3,Vector3(-2.4,0,0)],[.65,Vector3(0,0,.65)],[.8,Vector3(0,0,.65)],[1.3,Vector3(-.78,0,0)],[1.75,Vector3(-.78,0,0)]])
	equip.set_meta("non_damaging",true)
	equip.set_meta("phase",2)
	library.add_animation("equip",equip)
	var storm_awaken := make_clip({"at":0.0,"impact":1.1,"pose":"storm_lightning","weapon":"polearm"},READY,1.75)
	storm_awaken.set_meta("non_damaging",true)
	storm_awaken.set_meta("phase",3)
	library.add_animation("storm_awaken",storm_awaken)
	return library
