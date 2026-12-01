class_name BossReferenceChoreography
extends RefCounted

const LIBRARY = preload("res://assets/characters/animations/boss_reference_motion.tres")
const ALIASES := {"light":"diagonal","cross_cut":"diagonal","double_cut":"diagonal","advancing":"diagonal","retreat":"reverse","light_reverse":"reverse","rising_cut":"rising","overhead_cut":"overhead","heavy":"overhead","thrust":"thrust","sweep":"low_sweep"}

static func sample(actor: Fighter,clip: String) -> Dictionary:
	if not BossPressureDirector.applies(actor) or actor.attack_left<=0 or actor.scripted_effect_active and actor.ai_style!="oath": return {}
	if actor.weapon_controller!=null and actor.weapon_controller.pose_active(): return {}
	var name_: String = ALIASES.get(actor.attack_kind,"")
	var animation := actor.anim_player.get_animation(clip)
	if animation==null: return {}
	var at := actor.anim_player.current_animation_position
	var impact := animation.length*.65
	if clip.begins_with("oath/"):
		if animation.get_meta("non_damaging",false): return {}
		name_ = str(animation.get_meta("pose",""))
		if name_=="storm_lightning": name_ = "lightning"
		impact = float(animation.get_meta("impact_time",impact))
	elif clip.begins_with("arsenal/") or actor.attack_kind not in ALIASES: return {}
	else:
		# Retimed tells and recovery keep the existing contact split. Use the
		# animation's speed mapping rather than pretending every clip hits at 65%.
		var total := float(actor.get_meta("reference_duration",actor.anim_player.current_animation_length))
		impact = animation.length*float(actor.get_meta("reference_startup",total*.65))/maxf(.001,total)
	if not LIBRARY.has_animation(name_): return {}
	var normalized := at/maxf(.001,impact) if at<=impact else 1.0+.45*clampf((at-impact)/maxf(.001,animation.length-impact),0,1)
	var result := {"signature":actor.ai_style=="father","name":"boss_"+name_}
	var source := LIBRARY.get_animation(name_)
	for track in range(source.get_track_count()):
		result[str(source.track_get_path(track)).get_slice(":",1)] = CombatChoreography.channel_sample(source,track,normalized)
	return result
