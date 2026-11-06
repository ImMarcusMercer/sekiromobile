class_name SkillCatalog
extends RefCounted

# Original prototype Arts. Costs, durations and prices remain balance settings.
const ARTS := {
	"whirlwind": {"name": "Whirlwind Cut", "attack": "art_whirlwind", "animation": "art_whirlwind", "focus": 25.0, "cooldown": 5.0, "price": 60, "description": "A wide, powerful circular cut."},
	"piercing_gale": {"name": "Piercing Gale", "attack": "art_gale", "animation": "art_gale", "focus": 35.0, "cooldown": 7.0, "price": 80, "description": "A long thrust. Can be deflected or Mikiri countered."},
	"iron_descent": {"name": "Iron Descent", "attack": "art_descent", "animation": "art_descent", "focus": 40.0, "cooldown": 9.0, "price": 100, "description": "An overhead strike that heavily damages posture."},
	"flowing_edge": {"name": "Flowing Edge", "attack": "art_flow", "animation": "art_flow", "focus": 30.0, "cooldown": 6.0, "price": 90, "description": "Two quick alternating cuts; each can be defended."},
	"ash_reversal": {"name": "Ash Reversal", "attack": "art_reversal", "animation": "art_reversal", "focus": 30.0, "cooldown": 8.0, "price": 90, "description": "A 0.45 second deflect stance. A successful deflect answers with a cut."},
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

static func art_for_attack(kind: String) -> Dictionary:
	for entry in ARTS.values():
		if entry.attack == kind: return entry
	return {}

static func is_thrust(kind: String) -> bool:
	return kind in ["thrust", "charged", "art_gale"]
