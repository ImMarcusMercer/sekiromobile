class_name BossWeaponDefinitions
extends RefCounted

# Prototype authoring values. Damage rolls still use the indicated existing
# CombatRules profile; multipliers are exposed and default to 1, not HP buffs.
const ATTACKS := {
	"hammer_slam":{"weapon":"hammer","base":"heavy","pose":"slam","startup":0.95,"recovery":0.85,"range":3.2},
	"hammer_swing":{"weapon":"hammer","base":"cross_cut","pose":"swing","startup":0.8,"recovery":0.8,"range":3.3},
	"hammer_double":{"weapon":"hammer","base":"heavy","pose":"slam","startup":0.9,"recovery":0.65,"range":3.2,"follow":["hammer_slam"]},
	"hammer_ground":{"weapon":"hammer","base":"heavy","pose":"ground","startup":1.1,"recovery":1.0,"range":3.0},
	"hammer_delayed":{"weapon":"hammer","base":"heavy","pose":"slam","startup":1.45,"recovery":0.9,"range":3.2},
	"hammer_running":{"weapon":"hammer","base":"advancing","pose":"slam","startup":0.85,"recovery":0.8,"range":3.6,"advance":true},
	"bow_quick":{"weapon":"bow","base":"light","pose":"draw","startup":0.55,"recovery":0.5,"range":12.0},
	"bow_triple":{"weapon":"bow","base":"light","pose":"draw","startup":0.65,"recovery":0.2,"range":12.0,"follow":["bow_follow","bow_follow"]},
	"bow_follow":{"weapon":"bow","base":"light","pose":"draw","startup":0.35,"recovery":0.3,"range":12.0},
	"bow_charged":{"weapon":"bow","base":"heavy","pose":"draw","startup":1.35,"recovery":0.7,"range":12.0},
	"bow_jumping":{"weapon":"bow","base":"light","pose":"draw","startup":0.7,"recovery":0.3,"range":12.0,"jump":true,"follow":["bow_follow"]},
	"bow_retreat":{"weapon":"bow","base":"light_reverse","pose":"draw","startup":0.65,"recovery":0.55,"range":10.0,"retreat":true},
	"spear_straight":{"weapon":"spear","base":"light","pose":"thrust","startup":0.5,"recovery":0.45,"range":3.9},
	"spear_double":{"weapon":"spear","base":"light","pose":"thrust","startup":0.6,"recovery":0.3,"range":3.9,"follow":["spear_straight"]},
	"spear_delayed":{"weapon":"spear","base":"thrust","pose":"thrust","startup":1.25,"recovery":0.7,"range":4.0},
	"spear_sweep":{"weapon":"spear","base":"sweep","pose":"sweep","startup":1.1,"recovery":0.65,"range":3.8},
	"spear_advancing":{"weapon":"spear","base":"thrust","pose":"thrust","startup":1.0,"recovery":0.65,"range":4.2,"advance":true},
	"spear_combo":{"weapon":"spear","base":"cross_cut","pose":"swing","startup":0.65,"recovery":0.35,"range":3.8,"follow":["spear_straight","spear_retreat"]},
	"spear_retreat":{"weapon":"spear","base":"light_reverse","pose":"thrust","startup":0.6,"recovery":0.6,"range":3.9,"retreat":true}
}
const TUNING := {"hp_multiplier":1.0,"posture_multiplier":1.0,"arrow_speed":18.0,"arrow_life":1.2,"switch_duration":0.4}

static func profile(id: String) -> Dictionary:
	var definition: Dictionary = ATTACKS[id]
	var result := CombatRules.attack_profile(definition.base)
	result.hp_min *= TUNING.hp_multiplier
	result.hp_max *= TUNING.hp_multiplier
	result.posture_min *= TUNING.posture_multiplier
	result.posture_max *= TUNING.posture_multiplier
	result.reach = definition.range
	return result
