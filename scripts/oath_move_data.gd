class_name OathMoveData
extends RefCounted

# Original authored timings, not extracted footage. `at` starts anticipation;
# `impact` is its one authoritative contact, on the shared sequence clock.
static func strike(at: float, impact: float, attack: String, pose: String, weapon := "sword", recovery := 0.01) -> Dictionary:
	return {"at":at,"impact":impact,"attack":attack,"pose":pose,"weapon":weapon,"delay":0.0,"tell":impact-at,"strike_recovery":recovery}

static func move(title: String, phase: int, category: String, duration: float, steps: Array, reach: float, cooldown := 8.0) -> Dictionary:
	return {"name":title,"style":"oath","phase":phase,"max_phase":phase,"category":category,"timeline":true,"duration":duration,
		"recovery":duration-float(steps.back().get("impact",steps.back().at)),"orbit":0.0,"cooldown":cooldown,"range":Vector2(0,reach),"steps":steps}

static func definitions() -> Dictionary:
	var r := {}
	# 340ms ordinary beats allow the unchanged 260ms parry reaction plus a
	# 30Hz input retry; the delayed heavy gets an unmistakable longer beat.
	r.oath_oathkeepers_exchange = move("Oathkeeper’s Exchange",1,"ordinary",2.47,[strike(0,.54,"cross_cut","diagonal"),strike(.55,.88,"light_reverse","reverse"),strike(.89,1.22,"cross_cut","diagonal"),strike(1.23,1.82,"heavy","overhead","sword",.65)],3.0)
	r.oath_oathkeepers_exchange.motion = [{"from":.25,"to":.40,"right":.35}]
	r.oath_silent_draw = move("Silent Draw",1,"ordinary",1.60,[strike(0,.82,"cross_cut","draw"),strike(.83,1.16,"light_reverse","reverse","sword",.44)],3.5)
	r.oath_silent_draw.sheathed_until = .70
	r.oath_silent_draw.tell_label = "SILENT DRAW / TWO CUTS"
	r.oath_silent_draw.motion = [{"from":.70,"to":.82,"forward":.75}]
	r.oath_silent_draw_charged = move("Silent Draw — Charged Cross",1,"special",3.78,[strike(0,2.80,"cross_cut","draw"),strike(2.81,3.14,"light_reverse","reverse","sword",.64)],4.0,12.0)
	r.oath_silent_draw_charged.special_choice = true
	r.oath_silent_draw_charged.sheathed_until = 2.62
	r.oath_silent_draw_charged.motion = [{"from":2.62,"to":2.80,"forward":.9}]
	r.oath_silent_draw_charged.branch = {"at":1.60,"distance":1.8,"duration":3.25,"sheathed_until":1.60,"steps":[strike(1.60,1.95,"light","palm"),strike(1.96,2.60,"sweep","low_sweep","sword",.65)]}
	r.oath_vow_piercer = move("Vow-Piercer",1,"special",1.65,[strike(0,1.0,"thrust","thrust","sword",.65)],4.0,10.0)
	r.oath_vow_piercer.motion = [{"from":.08,"to":.35,"right":.35},{"from":.90,"to":1.05,"forward":1.1}]
	r.oath_parry_retort = move("Vow-Piercer — Parry Retort",1,"special",1.85,[strike(0,.46,"cross_cut","diagonal"),strike(.47,.78,"light","palm"),strike(.79,1.39,"thrust","thrust","sword",.46)],3.4,10.0)
	r.oath_parry_retort.condition = "deflected"
	r.oath_parry_retort.motion = [{"from":1.28,"to":1.43,"forward":.45}]
	r.oath_wind_cleaving_oath = move("Wind-Cleaving Oath",1,"ordinary",2.05,[{"at":0.0,"impact":1.25,"effect":"projectiles","tell":1.25,"count":1,"interval":.17,"speed":14.0,"life":.78,"warning":"","delay":0.0,"pose":"wind","weapon":"sword"}],10.0,10.0)
	r.oath_standard_of_ruin = move("Standard of Ruin",2,"ordinary",2.65,[strike(0,.85,"cross_cut","broad","polearm"),strike(.86,1.38,"rising_cut","rising","polearm"),strike(1.39,1.86,"overhead_cut","overhead","polearm",.79)],5.0)
	r.oath_standard_of_ruin.motion = [{"from":.24,"to":.70,"forward":.55,"right":.22},{"from":1.02,"to":1.30,"forward":.32},{"from":1.52,"to":1.78,"forward":.38}]
	r.oath_mixed_standard = move("Standard of Ruin — Crossed Standard",2,"ordinary",3.25,[strike(0,.52,"cross_cut","diagonal"),strike(.53,.86,"light_reverse","reverse"),strike(.87,1.47,"cross_cut","broad","polearm"),strike(1.48,1.99,"overhead_cut","overhead","polearm"),strike(2.0,2.65,"cross_cut","broad","polearm",.60)],4.7,10.0)
	r.oath_mixed_standard.motion = [{"from":.12,"to":.40,"forward":.28,"right":.18},{"from":1.04,"to":1.36,"forward":.42,"right":-.20},{"from":2.15,"to":2.48,"forward":.32}]
	var volley := {"at":0.0,"impact":.82,"effect":"projectiles","tell":.82,"count":5,"interval":.17,"speed":26.0,"life":.60,"warning":"","delay":0.0,"pose":"volley","weapon":"gun","vfx":"oath_bullet","same_lane":true}
	r.oath_fivefold_gale = move("Fivefold Gale",2,"ordinary",2.85,[volley],10.0,10.0)
	r.oath_fivefold_gale.motion = [{"from":.12,"to":.65,"forward":-.8,"right":.20}]
	var short_volley: Dictionary = volley.duplicate(true)
	short_volley.life = .30
	r.oath_fivefold_gale_thrust = move("Fivefold Gale — Pointed Oath",2,"special",2.85,[short_volley,strike(1.58,2.18,"thrust","thrust","polearm",.67)],4.0,12.0)
	r.oath_fivefold_gale_thrust.range = Vector2(2.0,4.0)
	r.oath_fivefold_gale_thrust.motion = [{"from":2.08,"to":2.22,"forward":.55}]
	r.oath_fivefold_gale.tell_label = "SIDEARM / FIVE SHOTS"
	r.oath_fivefold_gale_thrust.tell_label = "SIDEARM / FIVE SHOTS, THEN SPEAR THRUST"
	r.oath_storm_spear_verdict = move("Storm-Spear Verdict",2,"special",2.65,[{"at":0.0,"impact":1.80,"effect":"lanes","tell":1.80,"count":1,"warning":"lightning","delay":0.0,"pose":"lightning","weapon":"polearm"}],10.0,float(LightningState.TUNING.cooldown))
	r.oath_storm_spear_verdict.storm_impact = 1.85
	r.oath_storm_spear_verdict.storm_only = true
	r.oath_last_breath_reprise = move("Last Breath Reprise",2,"ordinary",3.35,[strike(0,.62,"cross_cut","diagonal"),strike(.63,1.35,"cross_cut","broad","polearm"),strike(1.36,2.48,"overhead_cut","overhead","polearm",.87)],4.8,20.0)
	r.oath_last_breath_reprise.condition = "once"
	r.oath_last_breath_reprise.hp_below = .35
	r.oath_last_breath_reprise.strict_hp = true
	r.oath_last_breath_reprise.motion = [{"from":.35,"to":.62,"forward":.35}]
	r.oath_last_breath_reprise.steps[2].hold_from = 1.95
	r.oath_last_breath_reprise.steps[2].hold_until = 2.40
	r.oath_retreating_standard = move("Standard of Ruin — Retreating Cleave",2,"ordinary",1.15,[strike(0,.45,"retreat","broad","polearm",.70)],4.4)
	r.oath_retreating_standard.motion = [{"from":.15,"to":.45,"forward":-1.2}]
	r.oath_leaping_standard = move("Standard of Ruin — Leaping Standard",2,"ordinary",1.85,[strike(0,1.10,"overhead_cut","leap","polearm",.75)],7.0,12.0)
	r.oath_leaping_standard.motion = [{"from":.45,"to":.85,"forward":2.0}]
	return r
