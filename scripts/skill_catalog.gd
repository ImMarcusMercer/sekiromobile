class_name SkillCatalog
extends RefCounted

# Original prototype Arts. Costs, durations and prices remain balance settings.
const ARTS := {
	"whirlwind": {"name": "Whirlwind Cut", "attack": "art_whirlwind", "animation": "art_whirlwind", "focus": 25.0, "cooldown": 5.0, "price": 60, "description": "A wide, powerful circular cut."},
	"piercing_gale": {"name": "Piercing Gale", "attack": "art_gale", "animation": "art_gale", "focus": 35.0, "cooldown": 7.0, "price": 80, "description": "A long thrust. Can be deflected or Mikiri countered."},
	"iron_descent": {"name": "Iron Descent", "attack": "art_descent", "animation": "art_descent", "focus": 40.0, "cooldown": 9.0, "price": 100, "description": "An overhead strike that heavily damages posture."},
	"flowing_edge": {"name": "Flowing Edge", "attack": "art_flow", "animation": "art_flow", "focus": 30.0, "cooldown": 6.0, "price": 90, "description": "Two quick alternating cuts; each can be defended."},
	"ash_reversal": {"name": "Ash Reversal", "attack": "art_reversal", "animation": "art_reversal", "focus": 30.0, "cooldown": 8.0, "price": 90, "description": "A 0.45 second deflect stance. A successful deflect answers with a cut."},
	"spear_pierce": {"name":"Spear / Needle Pierce","attack":"art_spear_pierce","animation":"weapons/spear_straight","weapon":"spear","focus":25.0,"cooldown":5.0,"price":90,"description":"Dash forward into a long-reaching spear thrust. Deflectable and vulnerable to Mikiri."},
	"spear_reaping": {"name":"Spear / Reaping Crescent","attack":"art_spear_reaping","animation":"weapons/spear_sweep","weapon":"spear","focus":35.0,"cooldown":7.0,"price":110,"description":"A low, wide spear sweep. Jump clear of the blade."},
	"spear_drive": {"name":"Spear / Driving Fang","attack":"art_spear_drive","animation":"weapons/spear_advancing","weapon":"spear","focus":40.0,"cooldown":8.0,"price":130,"description":"Advance behind two spear thrusts. Each contact can be deflected or countered."},
	"hammer_crash": {"name":"Hammer / Ironfall","attack":"art_hammer_crash","animation":"weapons/hammer_slam","weapon":"hammer","focus":40.0,"cooldown":8.0,"price":120,"description":"A committed overhead blow with heavy posture damage. Evade or deflect."},
	"hammer_wheel": {"name":"Hammer / Crushing Wheel","attack":"art_hammer_wheel","animation":"weapons/hammer_swing","weapon":"hammer","focus":35.0,"cooldown":7.0,"price":110,"description":"A broad hammer swing that controls space. Guard or deflect the impact."},
	"hammer_quake": {"name":"Hammer / Earthbreaker","attack":"art_hammer_quake","animation":"weapons/hammer_ground","weapon":"hammer","focus":50.0,"cooldown":11.0,"price":150,"description":"A slow ground slam and short ground-level shock ring. Jump or leave its radius."},
	"one_mind": {"name":"One Mind","attack":"art_one_mind","animation":"arsenal/one_mind","focus":55.0,"cooldown":12.0,"price":180,"description":"Hold to prepare while moving slowly. Release to dash into an upward slash, pause 1.3s, then deliver six rapid cuts. Tap attack during the burst or within 1.5s afterward for a sideways dash finisher. Interruption cancels the Art."},
	"mortal_draw": {"name":"Mortal Draw","attack":"art_mortal_draw","animation":"arsenal/mortal_draw","focus":50.0,"cooldown":11.0,"price":200,"description":"Spend 50 focus to draw the crimson back blade into two powerful projected cuts reaching 6.5m. Each cut can be guarded, deflected or evaded."},
}
const ITEMS := {
	"vitality_flask": {"name": "Vitality Flask", "short": "FLASK", "price": 10, "cast": 1.2, "description": "Restore 180-220 vitality. Interruptible drink."},
	"steadfast_charm": {"name": "Steadfast Charm", "short": "CHARM", "price": 12, "cast": 0.8, "description": "Remove 120-160 posture. Cannot escape stagger."},
	"crimson_sugar": {"name": "Crimson Sugar", "short": "CRIMSON", "price": 18, "cast": 0.8, "description": "12s: +15% vitality damage, +10% posture damage."},
	"blood_oath_sugar": {"name": "Blood Oath Sugar", "short": "OATH", "price": 20, "cast": 0.8, "description": "10s: -35% maximum vitality, +25% vitality and posture damage."},
}
const ITEM_COOLDOWN := 3.0
const BUFF_DURATION := 12.0
const ITEM_SLOTS := 2
const ART_SLOTS := 3
const RANKED_CAP := 2

static func short_art_name(id: String) -> String:
	return {"whirlwind":"WHIRL","piercing_gale":"GALE","iron_descent":"DESCENT","flowing_edge":"FLOW","ash_reversal":"REVERSAL","spear_pierce":"PIERCE","spear_reaping":"REAP","spear_drive":"DRIVE","hammer_crash":"IRONFALL","hammer_wheel":"WHEEL","hammer_quake":"QUAKE","one_mind":"ONE MIND","mortal_draw":"MORTAL DRAW"}.get(id,"EMPTY")

static func art_for_attack(kind: String) -> Dictionary:
	for entry in ARTS.values():
		if entry.attack == kind: return entry
	return {}

static func is_thrust(kind: String) -> bool:
	return kind in ["thrust", "charged", "art_gale", "art_spear_pierce", "art_spear_drive"]
