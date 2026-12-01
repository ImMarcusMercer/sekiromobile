class_name FighterAnimations
extends RefCounted

# Presentation construction is separate from fighter simulation and hit timing.
var actor: Fighter
var is_player: bool:
	get: return actor.is_player
var visual: Node3D:
	get: return actor.visual
var anim_player: AnimationPlayer:
	get: return actor.anim_player

func animation_track(animation: Animation, path: String, keys: Array) -> void:
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath("EditableLowPolyVisual" + ("" if path.begins_with(":") else "/") + path))
	animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
	for key in keys:
		animation.track_insert_key(track, key[0], key[1])

func build_animations() -> void:
	# Editable full-body controls (arms, torso, weapon and supporting legs).
	# Generation is opt-in; runtime never overwrites artist edits.
	var path := "res://assets/characters/animations/full_body_%s.tres" % ("player" if is_player else "enemy")
	if not actor.has_meta("generate_animation_library") and ResourceLoader.exists(path):
		var authored := (load(path) as AnimationLibrary).duplicate(true)
		if not is_player: align_sweep_windup(authored)
		anim_player.add_animation_library("", authored)
		return
	var library := AnimationLibrary.new()
	# Every clip keys the same joints, keeping transitions and interrupted attacks clean.
	for clip in ["idle", "light", "heavy", "block", "deflect", "parry", "block_hit", "hit", "stagger", "charge", "dash", "mikiri"]:
		var animation := Animation.new()
		var duration := 1.8
		var times: Array = [0.0, 0.9, 1.8]
		var sword: Array = [Vector3(-0.25, 0, -0.12), Vector3(-0.28, 0, -0.12), Vector3(-0.25, 0, -0.12)]
		var torso: Array = [Vector3.ZERO, Vector3(0.015, 0.025, 0), Vector3.ZERO]
		var right: Array = [Vector3(-0.12, 0, 0), Vector3(-0.14, 0, 0), Vector3(-0.12, 0, 0)]
		var left: Array = [Vector3.ZERO, Vector3(-0.03, 0, 0.03), Vector3.ZERO]
		var shift: Array = [Vector3(0, 1, 0), Vector3(0, 1.015, 0), Vector3(0, 1, 0)]
		if clip == "light" or clip == "heavy":
			var heavy: bool = clip == "heavy"
			var profile := CombatRules.attack_profile("heavy" if heavy else "light")
			var impact: float = profile.startup
			duration = impact + profile.recovery
			times = [0.0, impact * 0.65, impact - 0.06, impact, duration]
			sword = [Vector3(-0.25, 0, -0.12), Vector3(0.4, 0.2, -0.5), Vector3(0.55, 0.1, -0.5), Vector3(-1.65, -0.4, 0.55), Vector3(-0.25, 0, -0.12)]
			torso = [Vector3.ZERO, Vector3(-0.12, -0.6 if heavy else -0.4, -0.06), Vector3(-0.12, -0.65 if heavy else -0.42, -0.06), Vector3(0.2, 0.55, 0.06), Vector3.ZERO]
			right = [Vector3(-0.12, 0, 0), Vector3(-1.7 if heavy else -0.8, -0.25, -0.5), Vector3(-1.7 if heavy else -0.8, -0.3, -0.5), Vector3(-0.8, 0.65, 0.3), Vector3(-0.12, 0, 0)]
			left = [Vector3.ZERO, Vector3(-0.9, 0.3, 0.5), Vector3(-0.9, 0.3, 0.5), Vector3(-0.45, -0.25, 0.3), Vector3.ZERO]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.93, 0.08), Vector3(0, 0.93, 0.08), Vector3(0, 0.95, -0.22 if heavy else -0.13), Vector3(0, 1, 0)]
		elif clip in ["block", "deflect", "parry", "block_hit"]:
			duration = 1.2 if clip == "block" else (0.18 if clip == "deflect" else 0.26)
			times = [0.0, duration * 0.35, duration]
			sword = [Vector3(-0.35, 0, 1.0), Vector3(-0.45, 0.1, 1.1), Vector3(-0.35, 0, 1.0)]
			torso = [Vector3(0.06, -0.15, 0), Vector3(0.08, -0.12, 0), Vector3(0.06, -0.15, 0)]
			right = [Vector3(-0.95, 0, -0.22), Vector3(-1.0, 0, -0.22), Vector3(-0.95, 0, -0.22)]
			left = [Vector3(-1.0, -0.3, 0.4), Vector3(-1.04, -0.3, 0.4), Vector3(-1.0, -0.3, 0.4)]
			shift = [Vector3(0, 0.95, 0), Vector3(0, 0.94, 0.02), Vector3(0, 0.95, 0)]
			if clip == "parry" or clip == "block_hit":
				sword[1] = Vector3(-0.75, -0.3, 1.45 if clip == "parry" else 0.75)
				torso[1] = Vector3(-0.16, 0.25 if clip == "parry" else -0.3, -0.08)
				shift[1] = Vector3(0, 0.9, 0.12)
		elif clip == "hit":
			duration = 0.3
			times = [0.0, 0.07, duration]
			torso = [Vector3.ZERO, Vector3(-0.25, 0.2, -0.13), Vector3.ZERO]
			right = [Vector3(-0.12, 0, 0), Vector3(0.2, 0, -0.5), Vector3(-0.12, 0, 0)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.94, 0.12), Vector3(0, 1, 0)]
		elif clip == "stagger":
			duration = Fighter.STAGGER_DURATION if is_player else CombatRules.DEATHBLOW_WINDOW
			times = [0.0, 0.42, duration]
			torso = [Vector3.ZERO, Vector3(0.65, 0, -0.18), Vector3(0.5, 0, 0.12)]
			right = [Vector3(-0.12, 0, 0), Vector3(0.2, 0, -0.3), Vector3(0.15, 0, -0.2)]
			left = [Vector3.ZERO, Vector3(-0.35, 0, 0.4), Vector3(-0.3, 0, 0.2)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.65, 0.15), Vector3(0, 0.7, 0.1)]
		elif clip == "charge":
			duration = 0.3
			times = [0.0, 0.16, duration]
			sword = [Vector3(-0.25, 0, -0.12), Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, -0.1)]
			right = [Vector3(-0.12, 0, 0), Vector3(-0.35, -0.2, -0.1), Vector3(-0.35, -0.2, -0.1)]
			torso = [Vector3.ZERO, Vector3(0.05, -0.3, 0), Vector3(0.05, -0.3, 0)]
		elif clip == "dash" or clip == "mikiri":
			duration = CombatRules.DASH_DURATION if clip == "dash" else 0.55
			times = [0.0, duration * 0.35, duration]
			torso = [Vector3.ZERO, Vector3(0.4, 0.1, 0), Vector3(0.12, 0, 0)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.78, -0.1), Vector3(0, 0.95, 0)]
			right = [Vector3(-0.12, 0, 0), Vector3(0.4, 0.2, -0.3), Vector3(-0.12, 0, 0)]
			if clip == "mikiri":
				left = [Vector3.ZERO, Vector3(-0.8, 0, 0.5), Vector3.ZERO]
			else:
				times = [0.0, duration * 0.18, duration * 0.5, duration * 0.82, duration]
				shift = [Vector3(0, 1, 0), Vector3(0, 0.88, 0.02), Vector3(0, 0.82, -0.04), Vector3(0, 0.9, -0.03), Vector3(0, 1, 0)]
				torso = [Vector3.ZERO, Vector3(0.25, -0.12, 0), Vector3(0.32, -0.1, 0), Vector3(0.15, 0.04, 0), Vector3.ZERO]
				right = [Vector3(-0.12, 0, 0), Vector3(0.12, -0.12, -0.18), Vector3(0.3, -0.12, -0.2), Vector3(0.1, 0, -0.1), Vector3(-0.12, 0, 0)]
				left = [Vector3.ZERO, Vector3(-0.2, 0.1, 0.2), Vector3(-0.45, 0.2, 0.25), Vector3(-0.2, 0, 0.1), Vector3.ZERO]
				sword = [Vector3(-0.25, 0, -0.12), Vector3(0.55, 0, -0.4), Vector3(0.75, 0, -0.5), Vector3(0.3, 0, -0.3), Vector3(-0.25, 0, -0.12)]
		if clip == "stagger":
			torso = [Vector3.ZERO, Vector3(-0.45, 0, -0.08), Vector3(-0.4, 0, 0.06)]
			right = [Vector3(-0.12, 0, 0), Vector3(0.3, 0.2, -0.25), Vector3(0.2, 0.1, -0.2)]
			left = [Vector3.ZERO, Vector3(0.75, 0.1, 0.3), Vector3(0.65, 0, 0.25)]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.52, 0.04), Vector3(0, 0.52, 0.04)]
		animation.length = duration
		if clip in ["idle", "block", "charge"]:
			animation.loop_mode = Animation.LOOP_LINEAR
		var paths := ["UpperBody/RightArm/SwordPivot:rotation", "UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position"]
		var poses := [sword, torso, right, left, shift]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()):
				keys.append([times[j], poses[i][j]])
			animation_track(animation, paths[i], keys)
		animation_track(animation, "UpperBody/RightArm/SwordPivot:position", [[0.0, Vector3(0.01, -0.17, -0.05)], [duration, Vector3(0.01, -0.17, -0.05)]])
		animation_track(animation, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [duration * 0.35, Vector3(-0.2, 0.35, -0.45) if clip == "mikiri" else Vector3(-0.2, 0.1, -0.09)], [duration, Vector3(-0.2, 0.1, -0.09)]])
		if clip == "idle":
			# Deathblow animates the visual root; idle must own its reset too.
			animation_track(animation, ":rotation:x", [[0.0, 0.0], [duration, 0.0]])
			animation_track(animation, ":rotation:z", [[0.0, 0.0], [duration, 0.0]])
			animation_track(animation, ":position", [[0.0, Vector3.ZERO], [duration, Vector3.ZERO]])
		if clip == "stagger":
			for side in [-1.0, 1.0]:
				var label := "Left" if side < 0 else "Right"
				animation_track(animation, label + "Trouser:rotation", [[0, Vector3.ZERO], [0.42, Vector3(-1.15, 0, 0)], [duration, Vector3(-1.15, 0, 0)]])
				animation_track(animation, label + "Trouser:position", [[0, Vector3(side * 0.2, 0.52, 0)], [0.42, Vector3(side * 0.25, 0.36, -0.08)], [duration, Vector3(side * 0.25, 0.36, -0.08)]])
				animation_track(animation, label + "ShinGuard:rotation", [[0, Vector3.ZERO], [0.42, Vector3(1.35, 0, 0)], [duration, Vector3(1.35, 0, 0)]])
				animation_track(animation, label + "ShinGuard:position", [[0, Vector3(side * 0.2, 0.36, -0.02)], [0.42, Vector3(side * 0.25, 0.13, 0.2)], [duration, Vector3(side * 0.25, 0.13, 0.2)]])
		library.add_animation(clip, animation)
	build_utility_animations(library)
	build_deathblow_animations(library)
	build_attack_variations(library)
	build_special_animations(library)
	build_art_animations(library)
	for name_ in library.get_animation_list():
		if name_ == "stagger" or name_ in ["deathblow", "deathblow_victim"]: continue
		var clip := library.get_animation(name_)
		for side in [-1.0, 1.0]:
			var label := "Left" if side < 0 else "Right"
			animation_track(clip, label + "Trouser:rotation", [[0, Vector3.ZERO], [clip.length, Vector3.ZERO]])
			animation_track(clip, label + "Trouser:position", [[0, Vector3(side * 0.2, 0.52, 0)], [clip.length, Vector3(side * 0.2, 0.52, 0)]])
			animation_track(clip, label + "ShinGuard:rotation", [[0, Vector3.ZERO], [clip.length, Vector3.ZERO]])
			animation_track(clip, label + "ShinGuard:position", [[0, Vector3(side * 0.2, 0.36, -0.02)], [clip.length, Vector3(side * 0.2, 0.36, -0.02)]])
	build_stagger_recovery(library)
	build_locomotion(library)
	build_motion_refinements(library)
	if not is_player: build_peril_windups(library)
	polish_pose_transitions(library)
	anim_player.add_animation_library("", library)

func replace_pose_track(clip: Animation, path: String, keys: Array) -> void:
	var full_path := NodePath("EditableLowPolyVisual/" + path)
	var old := clip.find_track(full_path, Animation.TYPE_VALUE)
	if old >= 0: clip.remove_track(old)
	animation_track(clip, path, keys)
	clip.track_set_interpolation_type(clip.get_track_count() - 1, Animation.INTERPOLATION_CUBIC)

func build_stagger_recovery(library: AnimationLibrary) -> void:
	var source := library.get_animation("stagger")
	var idle := library.get_animation("idle")
	var recovery := Animation.new()
	recovery.length = 0.38
	for index in range(source.get_track_count()):
		var path := source.track_get_path(index)
		var finish_track := idle.find_track(path, Animation.TYPE_VALUE)
		if finish_track < 0: continue
		var start: Variant = source.track_get_key_value(index, source.track_get_key_count(index) - 1)
		var finish: Variant = idle.track_get_key_value(finish_track, 0)
		var track := recovery.add_track(Animation.TYPE_VALUE)
		recovery.track_set_path(track, path)
		for sample in [[0.0, 0.0], [0.10, 0.15], [0.28, 0.85], [0.38, 1.0]]:
			var value: Variant = start.lerp(finish, sample[1]) if start is Vector3 else lerpf(start, finish, sample[1])
			recovery.track_insert_key(track, sample[0], value)
	library.add_animation("stagger_recover", recovery)

func build_art_animations(library: AnimationLibrary) -> void:
	for pair in [["art_whirlwind", "spin"], ["art_gale", "thrust"], ["art_descent", "heavy"], ["art_flow", "light"], ["art_reversal", "parry"], ["flow_return", "light_reverse"]]:
		var clip := library.get_animation(pair[1]).duplicate(true) as Animation
		var duration := 0.45 if pair[0] == "art_reversal" else (clip.length if pair[0] == "flow_return" else float(CombatRules.attack_profile(pair[0]).startup + CombatRules.attack_profile(pair[0]).recovery))
		var original_duration := clip.length
		clip.length = duration
		for track in range(clip.get_track_count()):
			for key in range(clip.track_get_key_count(track)):
				var time := clip.track_get_key_time(track, key)
				if pair[0] == "art_flow":
					if is_equal_approx(time, original_duration): clip.track_set_key_time(track, key, duration)
				else: clip.track_set_key_time(track, key, time * duration / original_duration)
		var profile := CombatRules.attack_profile(pair[0])
		var impact := minf(duration * 0.8, float(profile.startup))
		if pair[0] == "art_gale":
			replace_pose_track(clip, "UpperBody:position", [[0, Vector3(0, 1, 0)], [impact * 0.7, Vector3(0, 0.86, 0.15)], [impact, Vector3(0, 0.95, -0.28)], [duration, Vector3(0, 1, 0)]])
		elif pair[0] == "art_descent":
			replace_pose_track(clip, "UpperBody:position", [[0, Vector3(0, 1, 0)], [impact * 0.75, Vector3(0, 1.04, 0.08)], [impact, Vector3(0, 0.75, -0.20)], [duration, Vector3(0, 1, 0)]])
			replace_pose_track(clip, "UpperBody/RightArm:rotation", [[0, Vector3(-0.12, 0, 0)], [impact * 0.75, Vector3(-2.5, -0.1, -0.2)], [impact, Vector3(-0.5, 0, 0)], [duration, Vector3(-0.12, 0, 0)]])
		elif pair[0] == "art_whirlwind":
			replace_pose_track(clip, "UpperBody:rotation", [[0, Vector3(0, 0, 0)], [impact, Vector3(0.12, -PI, 0)], [duration, Vector3(0, -TAU, 0)]])
			replace_pose_track(clip, "UpperBody:position", [[0, Vector3(0, 1, 0)], [impact, Vector3(0, 0.84, 0)], [duration, Vector3(0, 1, 0)]])
		elif pair[0] == "art_reversal":
			replace_pose_track(clip, "UpperBody:rotation", [[0, Vector3(0.04, -0.35, 0)], [0.22, Vector3(0.02, -0.25, 0)], [duration, Vector3(0.04, -0.35, 0)]])
		library.add_animation(pair[0], clip)

func build_locomotion(library: AnimationLibrary) -> void:
	for guarded in [false, true]:
		var source := library.get_animation("block" if guarded else "idle")
		var clip := source.duplicate(true) as Animation
		clip.length = 0.9 if guarded else 0.72
		clip.loop_mode = Animation.LOOP_LINEAR
		for track in range(clip.get_track_count()):
			for key in range(clip.track_get_key_count(track)):
				clip.track_set_key_time(track, key, source.track_get_key_time(track, key) * clip.length / source.length)
		var hips := []
		var torso := []
		var right := []
		var left := []
		for sample in range(9):
			var phase := float(sample) / 8 * TAU
			var time := float(sample) / 8 * clip.length
			hips.append([time, Vector3(0, (0.97 if guarded else 1.0) - (1 - cos(phase * 2)) * 0.013, 0)])
			torso.append([time, Vector3(0.06 if guarded else 0.035, sin(phase) * (0.025 if guarded else 0.055), sin(phase) * 0.018)])
			right.append([time, Vector3(-0.95 if guarded else -0.12 + sin(phase) * 0.07, 0, -0.22 if guarded else -0.025)])
			left.append([time, Vector3(-1.0 if guarded else -sin(phase) * 0.15, -0.3 if guarded else 0, 0.4 if guarded else 0.02)])
		replace_pose_track(clip, "UpperBody:position", hips)
		replace_pose_track(clip, "UpperBody:rotation", torso)
		replace_pose_track(clip, "UpperBody/RightArm:rotation", right)
		replace_pose_track(clip, "UpperBody/LeftArm:rotation", left)
		library.add_animation("guard_walk" if guarded else "walk", clip)

func align_sweep_windup(library: AnimationLibrary) -> void:
	# Retain the editable source library. Adapt its old held preparation in the
	# runtime copy so the stored clip and authoritative 0.4s cue stay in sync.
	if not library.has_animation("peril_sweep") or not library.has_animation("sweep"): return
	var clip := library.get_animation("peril_sweep")
	var old_windup := clip.length-library.get_animation("sweep").length
	var windup := CombatRules.peril_windup("sweep")
	if is_equal_approx(old_windup,windup) or old_windup <= .12: return
	for track in range(clip.get_track_count()):
		var keys := []
		for key in range(clip.track_get_key_count(track)):
			var at := clip.track_get_key_time(track,key)
			var mapped := at
			if at > old_windup: mapped += windup-old_windup
			elif at > .12: mapped = .12+(at-.12)/(old_windup-.12)*(windup-.12)
			keys.append([mapped,clip.track_get_key_value(track,key)])
		for key in range(clip.track_get_key_count(track)-1,-1,-1): clip.track_remove_key(track,key)
		for key in keys: clip.track_insert_key(track,key[0],key[1])
	clip.length += windup-old_windup

func build_peril_windups(library: AnimationLibrary) -> void:
	for kind in ["thrust", "spin", "sweep", "grab", "art_gale"]:
		var source_name: String = "thrust" if kind == "art_gale" else kind
		var source := library.get_animation(source_name)
		var clip := source.duplicate(true) as Animation
		var rate := 0.55 if kind == "thrust" else 1.0
		var windup := CombatRules.peril_windup(kind)
		clip.length = windup + source.length / rate
		for track in range(source.get_track_count()):
			var count := source.track_get_key_count(track)
			if count == 0: continue
			# Establish the recognizable ready pose in 120ms, hold, then strike.
			var ready_pose: Variant = source.track_get_key_value(track, mini(1, count - 1))
			for key in range(count - 1, -1, -1): clip.track_remove_key(track, key)
			clip.track_insert_key(track, 0.0, source.track_get_key_value(track, 0))
			clip.track_insert_key(track, 0.12, ready_pose)
			clip.track_insert_key(track, windup, ready_pose)
			for key in range(1, count):
				clip.track_insert_key(track, windup + source.track_get_key_time(track, key) / rate, source.track_get_key_value(track, key))
		library.add_animation("peril_" + kind, clip)

func build_special_animations(library: AnimationLibrary) -> void:
	for kind in ["aerial", "sweep", "grab"]:
		var profile := CombatRules.attack_profile(kind)
		var impact: float = profile.startup
		var duration: float = impact + profile.recovery
		var clip := Animation.new()
		clip.length = duration
		var torso := Vector3(0.35, -0.3, 0)
		var right := Vector3(-1.3, 0, -0.45)
		var left := Vector3(-0.8, 0.2, 0.3)
		var shift := Vector3(0, 0.85, 0)
		var sword := Vector3(-0.5, 0, -0.8)
		if kind == "sweep":
			torso = Vector3(0.45, -1.1, 0)
			right = Vector3(0.3, -0.8, -0.7)
			shift = Vector3(0, 0.55, 0)
			sword = Vector3(0, 0, -1.4)
		elif kind == "grab":
			torso = Vector3(0.1, 0, 0)
			right = Vector3(0.3, 0.4, -0.8)
			left = Vector3(-1.45, 0, 0.1)
			sword = Vector3(0.7, 0, -1.8)
		var poses := {"UpperBody:rotation": [Vector3.ZERO, torso, Vector3(0.4, 0.65, 0), Vector3.ZERO], "UpperBody/RightArm:rotation": [Vector3(-0.12, 0, 0), right, Vector3(-1.0, 0.5, 0.2), Vector3(-0.12, 0, 0)], "UpperBody/LeftArm:rotation": [Vector3.ZERO, left, left, Vector3.ZERO], "UpperBody:position": [Vector3(0, 1, 0), shift, shift, Vector3(0, 1, 0)], "UpperBody/RightArm/SwordPivot:rotation": [Vector3(-0.25, 0, -0.12), sword, Vector3(-1.0, 0, 0.8), Vector3(-0.25, 0, -0.12)]}
		var times := [0.0, impact * 0.7, impact, duration]
		for path in poses:
			var keys := []
			for i in range(4): keys.append([times[i], poses[path][i]])
			animation_track(clip, path, keys)
		animation_track(clip, "UpperBody/RightArm/SwordPivot:position", [[0, Vector3(0.01, -0.17, -0.05)], [duration, Vector3(0.01, -0.17, -0.05)]])
		animation_track(clip, "LeftBoot:position", [[0, Vector3(-0.2, 0.1, -0.09)], [duration, Vector3(-0.2, 0.1, -0.09)]])
		library.add_animation(kind, clip)

func build_attack_variations(library: AnimationLibrary) -> void:
	for kind in ["light", "light_reverse", "advancing", "retreat", "spin", "thrust", "cross_cut", "rising_cut", "overhead_cut", "double_cut"]:
		var profile := CombatRules.attack_profile(kind)
		var impact: float = profile.startup
		var duration: float = impact + profile.recovery
		var times: Array = [0.0, impact * 0.65, impact - 0.04, impact, duration]
		var sign_: float = -1.0 if kind == "light_reverse" else 1.0
		var sword: Array = [Vector3(-0.25, 0, -0.12), Vector3(0.25, 0, -1.0 * sign_), Vector3(0.3, 0, -1.0 * sign_), Vector3(-1.0, 0, 1.0 * sign_), Vector3(-0.25, 0, -0.12)]
		var torso: Array = [Vector3.ZERO, Vector3(-0.1, -0.4 * sign_, 0), Vector3(-0.1, -0.45 * sign_, 0), Vector3(0.16, 0.45 * sign_, 0), Vector3.ZERO]
		var right: Array = [Vector3(-0.12, 0, 0), Vector3(-0.5, -0.3 * sign_, -0.3 * sign_), Vector3(-0.5, -0.3 * sign_, -0.3 * sign_), Vector3(-0.8, 0.3 * sign_, 0.1), Vector3(-0.12, 0, 0)]
		var left: Array = [Vector3.ZERO, Vector3(-0.8, 0.3, 0.5), Vector3(-0.8, 0.3, 0.5), Vector3(-0.4, -0.2, 0.2), Vector3.ZERO]
		var shift: Array = [Vector3(0, 1, 0), Vector3(0, 0.95, 0.06), Vector3(0, 0.95, 0.06), Vector3(0, 0.94, -0.18), Vector3(0, 1, 0)]
		var grip: Array = [Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05)]
		if kind == "spin":
			torso = [Vector3.ZERO, Vector3(0.04, -2.0, 0), Vector3(0.08, -4.2, 0), Vector3(0.12, -TAU, 0), Vector3(0, -TAU, 0)]
			right = [Vector3(-0.12, 0, 0), Vector3(-0.4, 0, -0.9), Vector3(-0.4, 0, -0.9), Vector3(-0.4, 0, -0.9), Vector3(-0.12, 0, 0)]
			sword = [Vector3(-0.25, 0, -0.12), Vector3(-0.8, 0, -0.8), Vector3(-0.8, 0, -0.8), Vector3(-0.8, 0, -0.8), Vector3(-0.25, 0, -0.12)]
		elif kind == "thrust":
			sword = [Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, -0.1), Vector3(-1.2, 0, 0), Vector3(-0.25, 0, -0.12)]
			right = [Vector3(-0.35, 0, 0), Vector3(-0.35, -0.2, 0), Vector3(-0.35, -0.2, 0), Vector3(-0.35, 0, 0), Vector3(-0.12, 0, 0)]
			torso = [Vector3(0, -0.25, 0), Vector3(0, -0.35, 0), Vector3(0, -0.35, 0), Vector3(0.18, 0.15, 0), Vector3.ZERO]
			grip = [Vector3(0.01, -0.1, 0.12), Vector3(0.01, -0.1, 0.2), Vector3(0.01, -0.1, 0.2), Vector3(0.01, -0.08, -0.48), Vector3(0.01, -0.17, -0.05)]
		elif kind == "cross_cut":
			sword[1] = Vector3(0.55, -0.25, -1.4)
			sword[2] = sword[1]
			sword[3] = Vector3(-1.2, 0.3, 1.35)
			right[1] = Vector3(-1.05, -0.45, -0.5)
			right[2] = right[1]
			torso[1] = Vector3(-0.06, -0.65, -0.09)
			torso[2] = torso[1]
		elif kind == "rising_cut":
			sword = [Vector3(-0.25, 0, -0.12), Vector3(1.2, 0, 0.65), Vector3(1.2, 0, 0.65), Vector3(-1.3, 0, -0.9), Vector3(-0.25, 0, -0.12)]
			right = [right[0], Vector3(0.3, -0.25, 0.3), Vector3(0.3, -0.25, 0.3), Vector3(-1.6, 0.3, -0.3), right[4]]
			shift[1] = Vector3(0, 0.83, 0.04)
			shift[2] = shift[1]
			shift[3] = Vector3(0, 1.04, -0.1)
		elif kind == "overhead_cut":
			sword = [sword[0], Vector3(0.6, 0, -0.1), Vector3(0.7, 0, -0.1), Vector3(-1.8, 0, 0.1), sword[4]]
			right = [right[0], Vector3(-2.0, 0, -0.15), Vector3(-2.1, 0, -0.15), Vector3(-0.5, 0, 0), right[4]]
			torso = [Vector3.ZERO, Vector3(-0.14, -0.08, 0), Vector3(-0.14, -0.08, 0), Vector3(0.32, 0.1, 0), Vector3.ZERO]
		var animation := Animation.new()
		animation.length = duration
		var paths := ["UpperBody/RightArm/SwordPivot:rotation", "UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position", "UpperBody/RightArm/SwordPivot:position"]
		var poses := [sword, torso, right, left, shift, grip]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()): keys.append([times[j], poses[i][j]])
			animation_track(animation, paths[i], keys)
		animation_track(animation, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [duration, Vector3(-0.2, 0.1, -0.09)]])
		if library.has_animation(kind): library.remove_animation(kind)
		library.add_animation(kind, animation)

func build_utility_animations(library: AnimationLibrary) -> void:
	for kind in ["jump", "heal"]:
		var clip := Animation.new()
		clip.length = 0.7 if kind == "jump" else Fighter.HEAL_DURATION
		var times := [0.0, 0.12, 0.35, 0.7] if kind == "jump" else [0.0, 0.25, 0.9, Fighter.HEAL_DURATION]
		var torso := [Vector3.ZERO, Vector3(0.2, 0, 0), Vector3(0.1, 0, 0), Vector3.ZERO]
		var right := [Vector3(-0.12, 0, 0), Vector3(-0.6, 0, -0.4), Vector3(-0.35, 0, -0.2), Vector3(-0.12, 0, 0)]
		var left := [Vector3.ZERO, Vector3(-0.6, 0, 0.4), Vector3(-0.35, 0, 0.2), Vector3.ZERO]
		var shift := [Vector3(0, 1, 0), Vector3(0, 0.85, 0), Vector3(0, 0.93, 0), Vector3(0, 1, 0)]
		if kind == "heal":
			torso = [Vector3.ZERO, Vector3(-0.08, 0.1, 0), Vector3(-0.08, 0.1, 0), Vector3.ZERO]
			right = [Vector3(-0.12, 0, 0), Vector3(0.2, 0, -0.2), Vector3(0.2, 0, -0.2), Vector3(-0.12, 0, 0)]
			left = [Vector3.ZERO, Vector3(-2.4, 0, 0.65), Vector3(-2.4, 0, 0.65), Vector3.ZERO]
			shift = [Vector3(0, 1, 0), Vector3(0, 0.96, 0), Vector3(0, 0.96, 0), Vector3(0, 1, 0)]
		var paths := ["UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position"]
		var poses := [torso, right, left, shift]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()): keys.append([times[j], poses[i][j]])
			animation_track(clip, paths[i], keys)
		animation_track(clip, "UpperBody/RightArm/SwordPivot:rotation", [[0.0, Vector3(-0.25, 0, -0.12)], [clip.length, Vector3(-0.25, 0, -0.12)]])
		animation_track(clip, "UpperBody/RightArm/SwordPivot:position", [[0.0, Vector3(0.01, -0.17, -0.05)], [clip.length, Vector3(0.01, -0.17, -0.05)]])
		animation_track(clip, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [clip.length, Vector3(-0.2, 0.1, -0.09)]])
		library.add_animation(kind, clip)

func build_deathblow_animations(library: AnimationLibrary) -> void:
	var times: Array = [0.0, 0.28, 0.60, 0.90, 1.15, 1.60, 2.40]
	for victim in [false, true]:
		var clip := Animation.new()
		clip.length = 2.4
		var sword: Array = [Vector3(-0.25, 0, -0.12), Vector3(-1.1, 0, -0.15), Vector3(-1.2, 0, -0.1), Vector3(-1.0, 0, 0), Vector3(-1.0, 0, 0), Vector3(-0.5, 0, -0.2), Vector3(-0.25, 0, -0.12)]
		var right: Array = [Vector3(-0.12, 0, 0), Vector3(-0.35, -0.3, -0.12), Vector3(-0.35, -0.3, -0.12), Vector3(-0.65, 0.1, 0), Vector3(-0.65, 0.1, 0), Vector3(-0.3, 0.15, -0.1), Vector3(-0.12, 0, 0)]
		var left: Array = [Vector3.ZERO, Vector3(1.25, 0.25, 0.35), Vector3(1.55, 0.25, 0.35), Vector3(1.4, 0.2, 0.3), Vector3(0.9, 0, 0.3), Vector3(0.35, 0, 0.2), Vector3.ZERO]
		var torso: Array = [Vector3.ZERO, Vector3(0.06, -0.25, 0), Vector3(0.1, -0.4, 0), Vector3(-0.28, 0.18, 0), Vector3(-0.16, 0.25, 0), Vector3(0.05, 0.1, 0), Vector3.ZERO]
		var shift: Array = [Vector3(0, 1, 0), Vector3(0, 0.93, 0.04), Vector3(0, 0.9, 0.08), Vector3(0, 0.76, -0.18), Vector3(0, 0.8, -0.18), Vector3(0, 0.95, 0.04), Vector3(0, 1, 0)]
		var grip: Array = [Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.1, 0.2), Vector3(0.01, -0.1, 0.3), Vector3(0.01, -0.1, -0.48), Vector3(0.01, -0.1, -0.48), Vector3(0.01, -0.17, -0.05), Vector3(0.01, -0.17, -0.05)]
		if victim:
			sword = [Vector3(-0.25, 0, -0.12), Vector3(0.1, 0, -0.6), Vector3(0.1, 0, -0.6), Vector3(0.3, 0, -1.0), Vector3(0.4, 0, -1.2), Vector3(0.2, 0, -1.2), Vector3(0.2, 0, -1.2)]
			right = [Vector3.ZERO, Vector3(0.1, 0, -0.1), Vector3(0.1, 0, -0.1), Vector3(0.4, 0, -0.3), Vector3(0.5, 0, -0.4), Vector3(0.2, 0, -0.6), Vector3(0.2, 0, -0.6)]
			left = [Vector3.ZERO, Vector3(-0.35, 0, 0.3), Vector3(-0.35, 0, 0.3), Vector3(-0.7, 0, 0.5), Vector3(-0.6, 0, 0.5), Vector3(0.1, 0, 0.5), Vector3(0.1, 0, 0.5)]
			torso = [Vector3.ZERO, Vector3(0.35, 0, -0.08), Vector3(0.35, 0, -0.08), Vector3(-0.2, 0, 0.12), Vector3(-0.15, 0, 0.1), Vector3.ZERO, Vector3.ZERO]
			shift = [Vector3(0, 0.52, 0.04), Vector3(0, 0.52, 0.04), Vector3(0, 0.52, 0.04), Vector3(0, 0.58, 0.08), Vector3(0, 0.65, 0.1), Vector3(0, 0.8, 0), Vector3(0, 0.8, 0)]
			grip = []
			for _time in times: grip.append(Vector3(0.01, -0.17, -0.05))
		var paths := ["UpperBody/RightArm/SwordPivot:rotation", "UpperBody:rotation", "UpperBody/RightArm:rotation", "UpperBody/LeftArm:rotation", "UpperBody:position", "UpperBody/RightArm/SwordPivot:position"]
		var poses := [sword, torso, right, left, shift, grip]
		for i in range(paths.size()):
			var keys: Array = []
			for j in range(times.size()): keys.append([times[j], poses[i][j]])
			animation_track(clip, paths[i], keys)
		animation_track(clip, "LeftBoot:position", [[0.0, Vector3(-0.2, 0.1, -0.09)], [2.4, Vector3(-0.2, 0.1, -0.09)]])
		for side in [-1.0, 1.0]:
			var leg_name := "Left" if side < 0 else "Right"
			if victim:
				animation_track(clip, leg_name + "Trouser:rotation", [[0, Vector3(-1.15, 0, 0)], [0.9, Vector3(-1.15, 0, 0)], [1.7, Vector3(-0.35, 0, 0)], [2.4, Vector3(-0.35, 0, 0)]])
				animation_track(clip, leg_name + "Trouser:position", [[0, Vector3(side * 0.25, 0.36, -0.08)], [1.15, Vector3(side * 0.25, 0.36, -0.08)], [2.4, Vector3(side * 0.2, 0.4, 0)]])
				animation_track(clip, leg_name + "ShinGuard:rotation", [[0, Vector3(1.35, 0, 0)], [1.15, Vector3(1.35, 0, 0)], [2.4, Vector3(0.35, 0, 0)]])
				animation_track(clip, leg_name + "ShinGuard:position", [[0, Vector3(side * 0.25, 0.13, 0.2)], [1.15, Vector3(side * 0.25, 0.13, 0.2)], [2.4, Vector3(side * 0.2, 0.2, 0.2)]])
			else:
				animation_track(clip, leg_name + "Trouser:rotation", [[0, Vector3.ZERO], [0.28, Vector3(-0.3 if side < 0 else 0.1, 0, 0)], [0.9, Vector3(-0.4 if side < 0 else 0.1, 0, 0)], [2.4, Vector3.ZERO]])
				animation_track(clip, leg_name + "Trouser:position", [[0, Vector3(side * 0.2, 0.52, 0)], [0.28, Vector3(side * 0.2, 0.48, -0.18 if side < 0 else 0.12)], [1.15, Vector3(side * 0.2, 0.48, -0.18 if side < 0 else 0.12)], [2.4, Vector3(side * 0.2, 0.52, 0)]])
				animation_track(clip, leg_name + "ShinGuard:rotation", [[0, Vector3.ZERO], [2.4, Vector3.ZERO]])
				animation_track(clip, leg_name + "ShinGuard:position", [[0, Vector3(side * 0.2, 0.36, -0.02)], [2.4, Vector3(side * 0.2, 0.36, -0.02)]])
		if victim:
			# Roll the entire silhouette onto its back and hold the final pose.
			animation_track(clip, ":rotation:x", [[0.0, 0.0], [0.9, 0.0], [1.15, 0.25], [1.7, PI * 0.5], [2.4, PI * 0.5]])
			animation_track(clip, ":position:y", [[0.0, 0.0], [1.15, 0.0], [1.7, 0.25], [2.4, 0.25]])
		library.add_animation("deathblow_victim" if victim else "deathblow", clip)

func build_motion_refinements(library: AnimationLibrary) -> void:
	# Lower-body choreography shares the attack's real impact timestamps.
	# This runs before the extended enemy windups are generated.
	for name_ in ["light", "light_reverse", "advancing", "retreat", "cross_cut", "rising_cut", "overhead_cut", "double_cut", "heavy", "thrust", "spin", "sweep", "grab", "art_whirlwind", "art_gale", "art_descent", "art_flow", "flow_return", "art_reversal"]:
		if not library.has_animation(name_): continue
		var clip := library.get_animation(name_)
		var kind: String = "light_reverse" if name_ == "flow_return" else name_
		var impact := minf(float(CombatRules.attack_profile(kind).startup), clip.length * 0.8)
		var reverse: bool = name_ in ["light_reverse", "flow_return", "retreat"]
		var low: bool = name_ in ["sweep", "art_whirlwind", "rising_cut"]
		for side in [-1.0, 1.0]:
			var label := "Left" if side < 0 else "Right"
			var leading: bool = (side < 0) != reverse
			var step := -0.27 if leading else 0.16
			if name_ in ["thrust", "art_gale"]: step *= 1.45
			if name_ == "art_reversal": step *= 0.4
			var base := Vector3(side * 0.2, 0.1, -0.09)
			var coil := base + Vector3(side * 0.035, 0, step * 0.35)
			var strike := base + Vector3(side * (0.11 if low else 0.05), 0, step)
			replace_pose_track(clip, label + "Boot:position", [[0, base], [impact * 0.65, coil], [impact, strike], [clip.length * 0.9, strike.lerp(base, 0.35)], [clip.length, base]])
		# More distinct whole-body skills: recoil, coil, extension, follow-through.
		if name_ == "art_gale":
			replace_pose_track(clip, "UpperBody:rotation", [[0, Vector3(0,-0.2,0)], [impact*0.72,Vector3(-0.08,-0.65,-0.08)], [impact,Vector3(0.25,0.25,0.04)], [clip.length,Vector3.ZERO]])
		elif name_ == "art_flow":
			replace_pose_track(clip, "UpperBody:rotation", [[0,Vector3.ZERO], [impact*0.7,Vector3(-0.08,-0.55,-0.06)], [impact,Vector3(0.12,0.55,0.07)], [0.46,Vector3(-0.06,0.38,0)], [clip.length,Vector3.ZERO]])
		elif name_ == "art_descent":
			replace_pose_track(clip, "UpperBody:rotation", [[0,Vector3.ZERO], [impact*0.7,Vector3(-0.22,-0.15,0)], [impact,Vector3(0.38,0.12,0)], [impact+0.08,Vector3(0.29,0.12,0)], [clip.length,Vector3.ZERO]])
	# Crouched push-off, low transit, braking step; no change to dash invulnerability.
	var dash := library.get_animation("dash")
	replace_pose_track(dash, "UpperBody:position", [[0,Vector3(0,0.95,0)], [0.04,Vector3(0,0.78,-0.06)], [0.14,Vector3(0,0.83,-0.1)], [dash.length,Vector3(0,1,0)]])
	replace_pose_track(dash, "UpperBody:rotation", [[0,Vector3(0.12,0,0)], [0.05,Vector3(0.32,-0.1,0)], [0.15,Vector3(0.22,0.06,0)], [dash.length,Vector3.ZERO]])

func polish_pose_transitions(library: AnimationLibrary) -> void:
	# Subsample smoothstep between authored pose keys. Endpoints and clip
	# lengths stay exact; weapon tracks and authoritative events are untouched.
	for name_ in library.get_animation_list():
		var clip := library.get_animation(name_)
		for track in range(clip.get_track_count()):
			if clip.track_get_type(track) != Animation.TYPE_VALUE: continue
			var path := str(clip.track_get_path(track))
			if "SwordPivot" in path or "Creature" in path: continue
			var keys: Array = []
			for key in range(clip.track_get_key_count(track)):
				keys.append([clip.track_get_key_time(track, key), clip.track_get_key_value(track, key)])
			if keys.size() < 2: continue
			clip.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
			for index in range(keys.size() - 1):
				var start: Variant = keys[index][1]
				var finish: Variant = keys[index + 1][1]
				if not (start is Vector3 or start is float): continue
				for sample in range(1, 5):
					var t := float(sample) / 5.0
					var eased := smoothstep(0.0, 1.0, t)
					var value: Variant = start.lerp(finish, eased) if start is Vector3 else lerpf(start, finish, eased)
					clip.track_insert_key(track, lerpf(keys[index][0], keys[index + 1][0], t), value)

func retime_startup(source_name: String, original_startup: float, startup: float, duration: float) -> String:
	var source := anim_player.get_animation(source_name)
	var clip := source.duplicate(true) as Animation
	var original_duration := duration - (startup - original_startup)
	var source_impact := original_startup / maxf(original_duration, 0.001) * source.length
	clip.length = duration
	clip.set_meta("impact_time", startup)
	for track in range(clip.get_track_count()):
		var keys := []
		for key in range(clip.track_get_key_count(track)):
			keys.append([clip.track_get_key_time(track,key), clip.track_get_key_value(track,key)])
		for key in range(clip.track_get_key_count(track)-1,-1,-1): clip.track_remove_key(track,key)
		for key in keys:
			var time: float = key[0]
			var target := time / maxf(source_impact,0.001) * startup if time <= source_impact else startup + (time-source_impact) / maxf(source.length-source_impact,0.001) * (duration-startup)
			clip.track_insert_key(track,target,key[1])
	var id := "named_" + source_name
	var library := anim_player.get_animation_library("")
	if library.has_animation(id):
		if anim_player.assigned_animation == id: anim_player.stop()
		library.remove_animation(id)
	library.add_animation(id,clip)
	return id
