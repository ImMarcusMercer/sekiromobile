extends Node

# Weighted quadruped/dragon presentation. Own clips never resolve damage.
var actor: Fighter
var model: Node3D
var rig: Skeleton3D
var animator: AnimationPlayer
var role := ""
var bones := {}
var clock := 0.0
var selected := ""
var roots := []
var rest := {}
var anchors := {}
var old_cycles := {}

func find(prefix: String) -> int:
	var wanted := prefix.to_lower().replace("-","_").replace(".","_").replace(" ","_")
	for i in range(rig.get_bone_count()):
		var name_ := str(rig.get_bone_name(i)).to_lower().replace("-","_").replace(".","_").replace(" ","_")
		if name_ == wanted or name_.begins_with(wanted): return i
	return -1

func setup(fighter: Fighter, definition: Dictionary, calibration: Dictionary, id: String) -> void:
	actor = fighter
	role = id
	for child in actor.visual.get_children():
		if child is Node3D: child.hide()
	actor.katana_model.hide()
	actor.base_character.pose_driver.active = false
	model = load(definition.model).instantiate()
	model.name = "DownloadedCreature"
	actor.visual.add_child(model)
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	var lo := Vector3(calibration.min[0],calibration.min[1],calibration.min[2])
	var hi := Vector3(calibration.max[0],calibration.max[1],calibration.max[2])
	var fit := (5.0 if role == "dragon" else 2.8) / maxf(maxf(hi.x-lo.x,hi.z-lo.z),.01)
	model.scale *= fit
	model.position = Vector3(-(lo.x+hi.x)*.5,-lo.y,-(lo.z+hi.z)*.5)*fit
	for i in range(rig.get_bone_count()):
		rest[i] = rig.get_bone_global_rest(i)
		if rig.get_bone_parent(i) < 0: roots.append(i)
	var imported_players := model.find_children("*","AnimationPlayer",true,false)
	for player in imported_players: player.stop()
	if role == "dragon":
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			for surface in range(mesh.mesh.get_surface_count()):
				var original: Material = mesh.get_active_material(surface)
				if original is StandardMaterial3D and original.emission_enabled:
					var material := original.duplicate() as StandardMaterial3D
					material.emission_energy_multiplier = .12
					mesh.set_surface_override_material(surface,material)
		animator = imported_players[0] if not imported_players.is_empty() else null
		if animator != null:
			for clip_name in animator.get_animation_list():
				if clip_name == "RESET": continue
				var clip := animator.get_animation(clip_name)
				for track in range(clip.get_track_count()-1,-1,-1):
					if clip.track_get_type(track) not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D] or clip.track_get_path(track).get_subname_count() == 0: clip.remove_track(track)
				clip.loop_mode = Animation.LOOP_LINEAR
				selected = clip_name
				break
			if selected != "": animator.play(selected); animator.pause()
		# The publisher's single swimming clip is retained, not wolf source clips.
		set_process_priority(20)
		return
	var native := role == "wolf_one"
	var names := {"pelvis":"Bip001-Pelvis_", "spine":"Bip001-Spine_", "chest":"Bip001-Spine2_", "neck":"Bip001-Neck_", "head":"Bip001-Head_"}
	for part in names: bones[part] = find(names[part] if native else part)
	bones["tail"] = find("Bip001-Tail_" if native else "tail_0")
	bones["tail1"] = find("Bip001-Tail1_" if native else "tail_1")
	for side in ["l","r"]:
		for prefix in ["front","hind"]:
			var native_parts := ["UpperArm","Forearm","Hand"] if prefix == "front" else ["Thigh","Calf","Foot"]
			for index in range(3):
				var key: String = prefix+"_"+["upper","lower","paw"][index]+"_"+side
				bones[key] = find("Bip001-"+side.to_upper()+"-"+native_parts[index]+"_" if native else key)
	var head_point := actor.visual.to_local(rig.to_global((rest[bones.head] as Transform3D).origin))
	var hip_point := actor.visual.to_local(rig.to_global((rest[bones.pelvis] as Transform3D).origin))
	var direction := head_point - hip_point
	model.rotate_y(-atan2(-direction.x,-direction.z))
	build_original_clips()
	set_process_priority(20)

func build_original_clips() -> void:
	animator = AnimationPlayer.new()
	animator.name = "OriginalCreatureMotion"
	model.add_child(animator)
	animator.root_node = animator.get_path_to(model)
	var library := AnimationLibrary.new()
	for label in ["idle","walk","attack","hit","death","recovery"]:
		var clip := Animation.new()
		clip.length = 1.0
		clip.loop_mode = Animation.LOOP_LINEAR if label in ["idle","walk"] else Animation.LOOP_NONE
		for part in ["spine","chest","neck","head","tail","tail1"]:
			var bone: int = bones[part]
			if bone < 0: continue
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track,NodePath(str(model.get_path_to(rig))+":"+str(rig.get_bone_name(bone))))
			var world_axis := actor.visual.global_basis.y if str(part).begins_with("tail") else actor.visual.global_basis.x
			var axis: Vector3 = (rest[bone] as Transform3D).basis.inverse() * rig.global_basis.orthonormalized().inverse() * world_axis.normalized()
			for key in [[0.0,0.0],[.24,-.14],[.5,.24],[.72,.08],[1.0,0.0]]:
				var angle: float = key[1] if label == "attack" else sin(key[0]*TAU)*(.025 if label == "idle" else .06)
				if label == "hit": angle = sin(key[0]*PI)*-.22
				if label == "death": angle = key[0]*.30
				if label == "recovery": angle = -sin(key[0]*PI)*(.16 if part in ["spine","chest"] else .10)
				clip.track_insert_key(track,key[0],rig.get_bone_rest(bone).basis.get_rotation_quaternion()*Quaternion(axis.normalized(),angle))
		library.add_animation(label,clip)
	var recovery := library.get_animation("recovery")
	var path := "res://assets/characters/boss_models/"+role+"/original_motion.tres"
	if ResourceLoader.exists(path) and not bool(actor.get_meta("regenerate_creature_clips",false)):
		library = load(path).duplicate(true) as AnimationLibrary
	if not library.has_animation("recovery"): library.add_animation("recovery",recovery)
	animator.add_animation_library("original",library)
	# Editable native-rig clips, generated from this implementation, not supplied
	# wolf tracks. Keep one resource per role for inspection/re-authoring.
	# Exporting editable resources is handled by the review tool, not by a game
	# runtime that may have a read-only res:// directory on Android.

func _process(delta: float) -> void:
	if not is_instance_valid(actor): return
	clock += minf(delta,.05)
	rig.reset_bone_poses()
	if role == "dragon":
		if animator != null and selected != "": animator.seek(fposmod(clock,animator.get_animation(selected).length),true)
		# Root travel is controlled only by the gameplay proxy, never the clip.
		for bone in roots: rig.set_bone_pose_position(bone,rig.get_bone_rest(bone).origin)
		if actor.boss_recovery_left > 0:
			var channel := sin((1.0-actor.boss_recovery_left/CombatRules.BOSS_RECOVERY_DURATION)*PI)
			for bone in range(1,mini(12,rig.get_bone_count())): rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone)*Quaternion(Vector3.RIGHT,channel*.12))
		if actor.attack_left > 0:
			var strike := exp(-pow(actor.attack_impact_left/.24,2))
			for bone in range(1,mini(12,rig.get_bone_count())):
				rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone)*Quaternion(Vector3.RIGHT,strike*.035))
		return
	var clip := actor.anim_player.assigned_animation
	var label := "walk" if Vector2(actor.velocity.x,actor.velocity.z).length() > .2 else "idle"
	var sample := fposmod(clock,1.0)
	if actor.boss_recovery_left > 0:
		label = "recovery"; sample = clampf(1.0-actor.boss_recovery_left/CombatRules.BOSS_RECOVERY_DURATION,0,1)
	elif actor.attack_left > 0:
		label = "attack"
		var duration := maxf(actor.anim_player.current_animation_length,.01)
		sample = clampf(.5-actor.attack_impact_left/duration,0,1)
	elif clip == "deathblow_victim": label = "death"; sample = clampf(actor.anim_player.current_animation_position/maxf(actor.anim_player.current_animation_length,.01),0,1)
	elif actor.reaction_left > 0 or actor.stagger_left > 0: label = "hit"; sample = .5
	var full := "original/"+label
	if selected != full: animator.play(full); animator.pause(); selected = full
	animator.seek(sample,true)
	if label == "death":
		var root: int = bones.pelvis
		rig.set_bone_pose_rotation(root,rig.get_bone_rest(root).basis.get_rotation_quaternion()*Quaternion(Vector3.FORWARD,sample*1.2))
		return
	var speed := Vector2(actor.velocity.x,actor.velocity.z).length()
	for side in ["l","r"]:
		for prefix in ["front","hind"]:
			var key: String = prefix+"_paw_"+side
			var end: int = bones[key]
			if end < 0: continue
			var phase := fposmod(clock*(1.3+speed*.32)+(0.5 if side == "r" else 0.0)+(0.5 if prefix == "hind" else 0.0),1.0)
			var base := rig.to_global((rest[end] as Transform3D).origin)
			var goal := base
			if speed > .2:
				if phase < .6:
					if not anchors.has(key) or float(old_cycles.get(key,1)) >= .6 or anchors[key].distance_to(base) > .8: anchors[key] = base
					goal = anchors[key]
				else:
					var step := (phase-.6)/.4
					goal += actor.visual.global_basis * Vector3(0,sin(step*PI)*.12,-sin(step*TAU)*.18)
			old_cycles[key] = phase
			if label == "attack" and prefix == "front": goal += actor.visual.global_basis * Vector3(0,sin(sample*PI)*.18,-sin(sample*PI)*.25)
			solve_limb(bones[prefix+"_upper_"+side],bones[prefix+"_lower_"+side],end,rig.to_local(goal))

func solve_limb(upper: int, lower: int, end: int, goal: Vector3) -> void:
	if upper < 0 or lower < 0 or end < 0: return
	var root := rig.get_bone_global_pose(upper)
	var a: float = (rest[upper] as Transform3D).origin.distance_to((rest[lower] as Transform3D).origin)
	var b: float = (rest[lower] as Transform3D).origin.distance_to((rest[end] as Transform3D).origin)
	var offset := goal-root.origin
	if offset.length() < .0001: return
	var direction := offset.normalized()
	var distance := clampf(offset.length(),absf(a-b)+.001,a+b-.001)
	var pole := (rest[lower] as Transform3D).origin-(rest[upper] as Transform3D).origin
	pole -= direction*pole.dot(direction)
	if pole.length_squared() < .0001: pole = direction.cross(Vector3.RIGHT)
	var along := (a*a-b*b+distance*distance)/(2*distance)
	var knee := root.origin+direction*along+pole.normalized()*sqrt(maxf(0,a*a-along*along))
	root.basis = Basis(Quaternion((rig.get_bone_global_pose(lower).origin-root.origin).normalized(),(knee-root.origin).normalized()))*root.basis
	rig.set_bone_global_pose(upper,root)
	var forearm := rig.get_bone_global_pose(lower)
	var next := root.origin+direction*distance-forearm.origin
	if next.length_squared() < .0001: return
	forearm.basis = Basis(Quaternion((rig.get_bone_global_pose(end).origin-forearm.origin).normalized(),next.normalized()))*forearm.basis
	rig.set_bone_global_pose(lower,forearm)
