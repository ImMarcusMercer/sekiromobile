class_name CombatRules
extends RefCounted

const MAX_HP := 1000.0
const MAX_POSTURE := 800.0
const STARTING_HEARTS := 3
const DEFLECT_WINDOW := 0.180
const POSTURE_DELAY := 1.5
const GUARDED_RECOVERY_DELAY := 3.0
const GUARDED_RECOVERY_MULTIPLIER := 3.0

const HEAVY_SPEED := 1.08
const HOLD_THRUST_TIME := 0.30
const MIKIRI_WINDOW := 0.32
const DASH_DURATION := 0.22
const DASH_COOLDOWN := 0.55
const PERIL_WINDUP := 0.3 # Extra readable preparation for enemy kanji attacks.
const BLOCK_POSTURE_MULTIPLIER := 0.35
const ENEMY_BLOCK_PROTECTION := .98
const DEATHBLOW_WINDOW := 3.0
const SWEEP_HIT_LOCK := 0.2
const THRUST_POSTURE_MULTIPLIER := 1.15
const THRUST_KNOCKBACK_DURATION := 0.20
const THRUST_KNOCKBACK_SPEED := 11.25
const HIT_KNOCKBACK_SPEED := 4.5
const SPECIAL_HIT_LOCK := 0.3
const SWEEP_WINDUP := .40
const ENEMY_SWEEP_RADIUS := 3.8
const ENEMY_SWEEP_WIDTH := 5.8
const JUMP_COUNTER_BUFFER := .40
const JUMP_COUNTER_REACH := 4.0
const HEAD_STOMP_WINDOW := 1.25
const HEAD_STOMP_POSTURE := 90.0
const HEAD_STOMP_ESCAPE_SPEED := 5.0
const HEAD_STOMP_REACH := 1.10
const COUNTER_APPROACH_SPEED := 6.0
const JUMP_COUNTER_BOUNCE := 1.05
const HEAD_STOMP_BOUNCE := 1.20 # Second jump is higher than a normal dodge jump.
const BOSS_RECOVERY_DURATION := 1.8
const BOSS_RECOVERY_FRACTION := .30
const BOSS_RECOVERY_THRESHOLD := .60
const BOSS_RECOVERY_COOLDOWN := 20.0
const BOSS_RECOVERY_CHARGES := 2
const SPEAR_PIERCE_LUNGE_MULTIPLIER := .75
const PERIL_FALL_DURATION := .80
const PERIL_KNOCKBACK_DURATION := .28
const PERIL_KNOCKBACK_SPEED := 10.0
const DASH_SPEED := 11.5
const THRUST_LUNGE_SPEED := DASH_SPEED * 2.5 # Existing dash plus 150%.
const ENEMY_PERIL_HP := {
	"THRUST": Vector2(300,400),
	"SWEEP": Vector2(300,400),
	"SPIN": Vector2(300,400),
	"GRAB": Vector2(300,400),
	"SHOCK": Vector2(300,400),
}

static func attack_profile(kind: String) -> Dictionary:
	var profile := {"startup": 0.18, "recovery": 0.16, "hp_min": 16.0, "hp_max": 22.0, "posture_min": 26.0, "posture_max": 34.0, "reach": 2.65, "arc": 0.35}
	match kind:
		"cross_cut":
			profile.merge({"startup": 0.24, "recovery": 0.23, "hp_min": 22.0, "hp_max": 29.0, "width": 2.1}, true)
		"rising_cut":
			profile.merge({"startup": 0.28, "recovery": 0.22, "hp_min": 24.0, "hp_max": 31.0, "posture_min": 34.0, "posture_max": 44.0}, true)
		"overhead_cut":
			profile.merge({"startup": 0.42, "recovery": 0.26, "hp_min": 32.0, "hp_max": 42.0, "posture_min": 44.0, "posture_max": 56.0, "width": 1.1}, true)
		"double_cut":
			profile.merge({"startup": 0.20, "recovery": 0.48, "hp_min": 12.0, "hp_max": 17.0, "posture_min": 19.0, "posture_max": 26.0}, true)
		"heavy":
			profile.merge({"startup": 0.650 / HEAVY_SPEED, "recovery": 0.22 / HEAVY_SPEED, "hp_min": 40.0, "hp_max": 56.0, "posture_min": 54.0, "posture_max": 74.0}, true)
		"spin":
			profile.merge({"startup": 0.24, "recovery": 0.26, "hp_min": 18.0, "hp_max": 25.0, "posture_min": 32.0, "posture_max": 44.0, "reach": 2.9, "arc": -0.15}, true)
		"advancing", "sprint":
			profile.merge({"startup": 0.20, "recovery": 0.18, "hp_min": 18.0, "hp_max": 24.0, "reach": 2.95}, true)
		"retreat":
			profile.merge({"startup": 0.19, "recovery": 0.17, "reach": 2.8}, true)
		"thrust", "charged":
			profile.merge({"startup": 0.32, "recovery": 0.28, "hp_min": 44.0, "hp_max": 60.0, "posture_min": 58.0, "posture_max": 78.0, "reach": 3.4, "arc": 0.75}, true)
		"aerial":
			profile.merge({"startup": 0.16, "recovery": 0.22, "hp_min": 22.0, "hp_max": 30.0, "height": 0.4, "thickness": 1.8}, true)
		"bite", "peck":
			profile.merge({"startup": 0.24 if kind == "bite" else 0.18, "recovery": 0.30, "hp_min": 14.0, "hp_max": 20.0, "reach": 2.1, "height": 0.65, "thickness": 0.7}, true)
		"sweep":
			profile.merge({"startup": 0.72, "recovery": 0.4, "hp_min": 45.0, "hp_max": 60.0, "posture_min": 65.0, "posture_max": 85.0, "height": 0.18, "thickness": 0.25, "width": 4.5, "reach": 3.1}, true)
		"grab":
			profile.merge({"startup": 0.85, "recovery": 0.65, "hp_min": 100.0, "hp_max": 130.0, "posture_min": 40.0, "posture_max": 55.0, "reach": 1.65, "width": 0.8}, true)
		"art_whirlwind":
			profile = attack_profile("spin")
			profile.merge({"hp_min": 60.0, "hp_max": 72.0, "posture_min": 90.0, "posture_max": 110.0, "width": 6.0, "reach": 3.3}, true)
		"art_gale":
			profile = attack_profile("thrust")
			profile.merge({"hp_min": 85.0, "hp_max": 100.0, "posture_min": 95.0, "posture_max": 115.0, "reach": 4.2}, true)
		"art_descent":
			profile = attack_profile("heavy")
			profile.merge({"hp_min": 65.0, "hp_max": 80.0, "posture_min": 160.0, "posture_max": 190.0}, true)
		"art_flow":
			profile.merge({"startup": 0.18, "recovery": 0.52, "hp_min": 28.0, "hp_max": 34.0, "posture_min": 40.0, "posture_max": 50.0}, true)
		"art_spear_pierce":
			profile.merge({"startup":.38,"recovery":.40,"hp_min":55.0,"hp_max":65.0,"posture_min":70.0,"posture_max":85.0,"reach":4.0},true)
		"art_spear_reaping":
			profile.merge({"startup":.62,"recovery":.55,"hp_min":60.0,"hp_max":75.0,"posture_min":95.0,"posture_max":110.0,"reach":3.8,"width":5.2,"height":.35,"thickness":.35},true)
		"art_spear_drive":
			profile.merge({"startup":.55,"recovery":.80,"hp_min":35.0,"hp_max":45.0,"posture_min":45.0,"posture_max":60.0,"reach":4.2},true)
		"art_hammer_crash":
			profile.merge({"startup":.85,"recovery":.75,"hp_min":85.0,"hp_max":100.0,"posture_min":170.0,"posture_max":195.0,"reach":3.3,"width":1.2},true)
		"art_hammer_wheel":
			profile.merge({"startup":.65,"recovery":.65,"hp_min":55.0,"hp_max":70.0,"posture_min":95.0,"posture_max":120.0,"reach":3.5,"width":4.5},true)
		"art_hammer_quake":
			profile.merge({"startup":1.05,"recovery":.90,"hp_min":90.0,"hp_max":110.0,"posture_min":200.0,"posture_max":230.0,"reach":3.5,"width":7.0,"height":.20,"thickness":.35,"radial":true},true)
		"art_one_mind":
			profile.merge({"startup":.35,"recovery":3.45,"hp_min":40.0,"hp_max":50.0,"posture_min":65.0,"posture_max":75.0,"reach":3.2,"width":4.0},true)
		"art_one_mind_finish":
			profile.merge({"startup":.24,"recovery":.52,"hp_min":40.0,"hp_max":50.0,"posture_min":100.0,"posture_max":120.0,"reach":3.6,"width":4.2},true)
		"art_mortal_draw":
			profile.merge({"startup":.62,"recovery":1.50,"hp_min":140.0,"hp_max":180.0,"posture_min":100.0,"posture_max":125.0,"reach":6.5,"width":4.8},true)
		"father_dragon_slash":
			profile.merge({"startup":.96,"recovery":.24,"hp_min":90.0,"hp_max":110.0,"posture_min":100.0,"posture_max":120.0,"reach":3.3,"width":3.4},true)
		"father_backstab":
			profile.merge({"startup":.60,"recovery":1.10,"hp_min":280.0,"hp_max":340.0,"posture_min":260.0,"posture_max":330.0,"reach":2.1,"width":.85},true)
	if SkillCatalog.is_thrust(kind): profile.merge({"width": 0.65, "thickness": 0.65}, true)
	if kind in ["spin", "art_whirlwind"]: profile["radial"] = true
	return profile

static func enemy_peril_health(kind: String) -> Vector2:
	# Scripted spin hazards use a separate hit kind to remain unblockable.
	var category := "SPIN" if kind == "ring_burst" else warning_type(kind)
	return ENEMY_PERIL_HP.get(category,Vector2.ZERO)

static func roll_damage(profile: Dictionary, rng: RandomNumberGenerator, kind := "", enemy := false) -> Dictionary:
	# A single roll correlates HP and posture damage.
	var t := rng.randf()
	var band := enemy_peril_health(kind) if enemy else Vector2.ZERO
	var health := lerpf(band.x,band.y,t) if band != Vector2.ZERO else lerpf(profile.hp_min,profile.hp_max,t)
	return {"hp": health, "posture": lerpf(profile.posture_min, profile.posture_max, t)}

static func recovery_per_second(hp_ratio: float) -> float:
	if hp_ratio > 0.75: return 36.0
	if hp_ratio > 0.50: return 28.0
	if hp_ratio > 0.25: return 20.0
	return 12.0

# Central warning categories shared by the icon, hint text, and warning sound.
# New special attacks can opt in here without changing UI animation code.
static func warning_type(kind: String) -> String:
	match kind:
		"thrust", "charged", "art_gale", "art_spear_pierce", "art_spear_drive": return "THRUST"
		"art_spear_reaping", "art_hammer_quake": return "SWEEP"
		"spin": return "SPIN"
		"sweep": return "SWEEP"
		"grab": return "GRAB"
		"lightning": return "SHOCK"
		_: return ""


static func warning_glyph(category: String) -> String:
	return {"GRAB": "\u6355", "SWEEP": "\u8599", "THRUST": "\u7a81", "SHOCK": "\u96fb"}.get(category, "\u5371")


static func peril_windup(kind: String) -> float:
	return SWEEP_WINDUP if warning_type(kind) == "SWEEP" else PERIL_WINDUP

static func glint_lead(kind: String) -> float:
	return 0.38 if kind == "sweep" else 0.20
