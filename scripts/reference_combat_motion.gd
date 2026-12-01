class_name ReferenceCombatMotion
extends RefCounted

# Original control poses studied from the owner's videos, not extracted clips.
# Metres in the gameplay visual frame; +Y is the blade axis. No damage code.
static func interpolate(at: float, keys: Array) -> Dictionary:
	for i in range(1, keys.size()):
		if at <= float(keys[i][0]):
			var t := smoothstep(float(keys[i-1][0]), float(keys[i][0]), at)
			var grip: Vector3 = keys[i-1][1].lerp(keys[i][1],t)
			var blade: Vector3 = keys[i-1][2].normalized().slerp(keys[i][2].normalized(),t)
			return {"grip":grip,"blade":blade}
	return {"grip":keys.back()[1],"blade":keys.back()[2].normalized()}

static func one_mind(at: float) -> Dictionary:
	if at >= PlayerArsenal.ONE_MIND_BURST_START and at <= PlayerArsenal.ONE_MIND_BURST_END:
		var phase := (at-PlayerArsenal.ONE_MIND_BURST_START)*TAU*5
		return {"grip":Vector3(sin(phase)*.18,1.77+cos(phase)*.13,-.46),"blade":Vector3(cos(phase)*.8,.30,-.6).normalized()}
	return interpolate(at,[
		[0.0,Vector3(-.08,1.62,-.65),Vector3(.08,-.25,-1)],
		[.12,Vector3(-.22,1.46,-.48),Vector3(.45,-.55,-.8)],
		[.35,Vector3(.27,2.02,-.50),Vector3(-.18,.96,-.20)],
		[.58,Vector3(.30,1.88,-.42),Vector3(-.30,.92,-.15)],
		[1.50,Vector3(.27,1.86,-.45),Vector3(-.30,.92,-.15)],
		[1.65,Vector3(-.24,1.73,-.54),Vector3(-.8,.2,-.6)],
		[2.15,Vector3(.28,1.83,-.50),Vector3(.78,.3,-.6)],
		[2.55,Vector3(.38,1.51,-.34),Vector3(.5,.1,-.85)],
		[PlayerArsenal.ONE_MIND_DURATION,Vector3(.43,1.22,.02),Vector3(0,-.35,-.94)]])

static func mortal_draw(at: float) -> Dictionary:
	return interpolate(at,[
		[0.0,Vector3(.26,2.18,.12),Vector3(-.3,.4,.85)],
		[.23,Vector3(.40,2.13,-.12),Vector3(.3,.95,.1)],
		[.43,Vector3(0.18,1.82,-0.4),Vector3(.9,.25,-.3)],
		[.62,Vector3(-0.18,1.7,-0.48),Vector3(-.8,.15,-.6)],
		[.82,Vector3(-0.18,1.7,-0.44),Vector3(-.9,.2,-.3)],
		[1.06,Vector3(-0.18,2.02,-0.28),Vector3(-.5,.84,-.2)],
		[1.25,Vector3(0.18,1.7,-0.48),Vector3(.8,-.15,-.6)],
		[1.50,Vector3(0.18,1.7,-0.35),Vector3(.75,-.3,-.6)],
		[1.90,Vector3(.27,2.12,.10),Vector3(-.3,.4,.85)],
		[2.0,Vector3(.45,1.65,-.40),Vector3(.2,-.25,-.94)],
		[2.12,Vector3(.43,1.22,.02),Vector3(0,-.35,-.94)]])

static func dragon_flash(at: float, tell: float) -> Dictionary:
	return interpolate(at,[
		[0.0,Vector3(.18,2.05,-.26),Vector3(.1,.98,.12)],
		[tell*.40,Vector3(.10,2.24,-.10),Vector3(0,.55,.83)],
		[tell*.64,Vector3(.28,2.20,-.14),Vector3(0,.65,.76)],
		[tell-.24,Vector3(-.16,1.74,-.46),Vector3(-.65,-.55,-.5)],
		[tell+.24,Vector3(.10,1.72,-.46),Vector3(0,-.5,-.86)],
		[tell+.65,Vector3(.28,1.64,-.40),Vector3(-.25,.8,-.5)],
		[tell+1.8,Vector3(.43,1.22,.02),Vector3(0,-.35,-.94)]])
