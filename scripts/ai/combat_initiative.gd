class_name CombatInitiative
extends RefCounted

const BASIC := ["light","light_reverse","advancing","retreat","cross_cut","rising_cut","double_cut","aerial"]
const TUNING := {
	"memory_seconds":3.0, "memory_limit":12,
	"counter_lifetime":1.4, "counter_cooldown":1.2, "yield_seconds":.45,
	"heavy_commit_lead":.18, "heavy_brace_after_hits":2, "heavy_guard_reset":false,
	"guard_after_hit":.85, "guard_after_block":.45,
	"creature_after_hits":2, "creature_hit_window":1.2, "creature_evade_cooldown":1.4,
	"oath_counter_string":true, "oath_counter_fast_startup_max":.65,
	"oath_pressure_threshold":.35, "oath_cadence_beats":2,
}
var actor: Fighter
var attacks: Array[Dictionary] = []
var seen_serial := -1
var pressure := 0.0
var cadence := 0.0
var repeated_direction := 0
var unguarded := 0.0
var failed_attacks := 0
var defenses := {"successful":0,"failed":0}
var counter_until := -1.0
var counter_after := -1.0
var next_counter := -1.0
var committed_serial := -1
var committed_generation := -1
var yield_until := -1.0
var anticipated_serial := -1
var missed_serial := -1
var reserved := false
var last_hit_at := -100.0
var last_block_at := -100.0
var hit_streak := 0

func observe(seen: Dictionary,delta: float) -> void:
	var now := actor.journal.elapsed
	if counter_until>=0 and now>=counter_until:
		counter_until = -1; reserved = false
		actor.journal.record("initiative_expired",{})
	while not attacks.is_empty() and now-float(attacks[0].at)>TUNING.memory_seconds: attacks.pop_front()
	if seen.is_empty() or not bool(seen.get("visible",false)):
		pressure = maxf(0,pressure-delta); return
	# Punishing a real opening is legitimate offense, not a spam pattern.
	var vulnerable := actor.stagger_left>0 or (actor.reaction_left>0 and not actor.guarding) or actor.boss_recovery_left>0 or (actor.attack_left>0 and actor.attack_done)
	if vulnerable:
		if seen.attacking: seen_serial = int(seen.serial)
		pressure = maxf(0,pressure-delta); return
	if seen.guard and float(seen.guard_duration)>.35:
		attacks.clear(); pressure = 0
	unguarded = minf(6,unguarded+delta) if not seen.guard else 0.0
	if int(seen.serial)!=seen_serial and seen.attacking:
		seen_serial = int(seen.serial)
		var profile := CombatRules.attack_profile(str(seen.kind))
		var started := float(seen.at)-maxf(0,float(profile.startup)+float(profile.recovery)-float(seen.remaining))
		attacks.append({"at":started,"kind":str(seen.kind),"direction":seen.get("direction",Vector3.ZERO)})
		while attacks.size()>TUNING.memory_limit: attacks.pop_front()
		if not BASIC.has(str(seen.kind)): attacks.clear()
	var basics := 0; repeated_direction = 0
	var previous := Vector3.ZERO
	for entry in attacks:
		if BASIC.has(str(entry.kind)): basics += 1
		if previous.dot(entry.direction)>.85: repeated_direction += 1
		previous = entry.direction
	cadence = float(attacks.size()-1)/maxf(.25,float(attacks.back().at)-float(attacks[0].at)) if attacks.size()>1 else 0.0
	pressure = clampf((basics-1)/4.0,0,1)
	if cadence<1: pressure *= .5
	if seen.guard: pressure = maxf(0,pressure-delta*2)
	if seen.get("missed",false) and int(seen.serial)!=missed_serial:
		missed_serial = int(seen.serial); failed_attacks = mini(12,failed_attacks+1)

func defended(result: String) -> void:
	if result=="HIT":
		hit_streak = hit_streak+1 if actor.journal.elapsed-last_hit_at<TUNING.creature_hit_window else 1
		last_hit_at = actor.journal.elapsed
		defenses.failed = mini(12,int(defenses.failed)+1); return
	if result not in ["BLOCK","DEFLECT"]: return
	hit_streak = 0
	last_block_at = actor.journal.elapsed
	defenses.successful = mini(12,int(defenses.successful)+1)
	if result!="DEFLECT" or actor.journal.elapsed<next_counter: return
	counter_after = actor.journal.elapsed+AICombatProfile.for_actor(actor).reaction_delay
	counter_until = actor.journal.elapsed+TUNING.counter_lifetime
	actor.journal.record("initiative_gained",{"reason":"deflection","after":counter_after})

func ready() -> bool:
	var now := actor.journal.elapsed
	return now>=counter_after and now<counter_until and now>=next_counter and now>=yield_until

func defensive_reset() -> bool:
	return actor.journal.elapsed-last_hit_at<TUNING.guard_after_hit or actor.journal.elapsed-last_block_at<TUNING.guard_after_block

func anticipate(accuracy: float) -> bool:
	if attacks.size()<3 or pressure<.4 or anticipated_serial==seen_serial or not actor.guarding or not actor.journal.can_act(actor): return false
	var last := attacks.size()-1
	var interval: float = float(attacks[last].at)-float(attacks[last-1].at)
	var earlier: float = float(attacks[last-1].at)-float(attacks[last-2].at)
	var next_kind := str(attacks[last].kind)
	if interval<.2 or interval>.8: return false
	if absf(interval-earlier)>.08:
		if actor.ai_style!="oath" or attacks.size()<5: return false
		var third: float = float(attacks[last-2].at)-float(attacks[last-3].at)
		var fourth: float = float(attacks[last-3].at)-float(attacks[last-4].at)
		if absf(interval-third)>.08 or absf(earlier-fourth)>.08: return false
		# Learn A/B/A/B cadence from past visible starts, never the next input.
		interval = earlier; next_kind = str(attacks[last-1].kind)
	var expected := float(attacks[last].at)+interval+float(CombatRules.attack_profile(next_kind).startup)
	if actor.journal.elapsed<expected-.10 or actor.journal.elapsed>expected+.03: return false
	anticipated_serial = seen_serial
	if actor.rng.randf()>accuracy: return false
	# A genuine timed guard based only on prior observed cadence. It can whiff,
	# expires normally and fails if the player pauses or varies their rhythm.
	actor.deflect_left = CombatRules.DEFLECT_WINDOW
	actor.anim_player.play("deflect",.06)
	actor.journal.record("anticipated_guard",{"predicted_impact":expected,"observed_serial":seen_serial})
	return true

func commit() -> void:
	reserved = false
	committed_serial = actor.attack_serial
	if actor.ai_style=="oath" and actor.move_sequence!=null and actor.move_sequence.active_id!="": committed_generation = actor.move_sequence.generation
	next_counter = actor.journal.elapsed+TUNING.counter_cooldown
	counter_until = -1
	actor.journal.record("initiative_counter",{"serial":committed_serial,"kind":actor.attack_kind})

func yielded() -> void:
	committed_serial = -1; counter_until = -1
	committed_generation = -1
	attacks.clear(); pressure = 0
	yield_until = actor.journal.elapsed+TUNING.yield_seconds
	actor.journal.record("initiative_yielded",{"reason":"opponent_deflection"})

func resists_basic(kind: String) -> bool:
	if not BASIC.has(kind) or actor.attack_left<=0 or actor.attack_done or actor.stagger_left>0: return false
	# A deflection-earned, visibly announced retaliation is a single commitment,
	# never immunity during its recovery. Heavy commitment starts after its tell.
	if actor.attack_serial==committed_serial: return true
	# Oath's earned retaliation is an authored combination. Later windups keep
	# that earned commitment; gaps/recovery and player deflections still release it.
	if actor.ai_style=="oath" and actor.move_sequence!=null and actor.move_sequence.active_id!="" and actor.move_sequence.generation==committed_generation: return true
	var heavy := actor.attack_kind in ["heavy","overhead_cut"]
	if actor.weapon_controller!=null and actor.weapon_controller.mode=="hammer": heavy = true
	if actor.ai_style in ["hound","rooster","dragon","demon"]: heavy = actor.attack_kind in ["bite","heavy","advancing"]
	if not heavy: return false
	# After repeated flinches, a heavy user visibly braces the next heavy
	# windup. Recovery is still handled above and remains punishable.
	var hammer_user := actor.ai_style in ["colossus","warden","sentinel"] or (actor.weapon_controller!=null and actor.weapon_controller.mode=="hammer")
	if hammer_user and hit_streak>=TUNING.heavy_brace_after_hits and defensive_reset(): return true
	var profile := actor.active_attack_profile()
	var startup: float = float(actor.weapon_strike_profile.get("startup",profile.startup))
	return actor.attack_impact_left<=maxf(0,startup-TUNING.heavy_commit_lead)
