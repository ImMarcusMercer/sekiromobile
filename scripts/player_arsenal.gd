class_name PlayerArsenal
extends RefCounted

const WEAPON_MOVES := {"spear_pierce":"spear_straight","spear_reaping":"spear_sweep","spear_drive":"spear_advancing","hammer_crash":"hammer_slam","hammer_wheel":"hammer_swing","hammer_quake":"hammer_ground"}
const ONE_MIND_MOVE_MULTIPLIER := .30
const ONE_MIND_DRAW := .35
const ONE_MIND_PAUSE := 1.30
const ONE_MIND_BURST_START := ONE_MIND_DRAW+ONE_MIND_PAUSE
const ONE_MIND_BURST_END := ONE_MIND_BURST_START+.50
const ONE_MIND_FINISH_AT := ONE_MIND_BURST_END+.12
const ONE_MIND_FINISH_WINDOW := 1.50
const ONE_MIND_FINISH_END := ONE_MIND_BURST_END+ONE_MIND_FINISH_WINDOW
const ONE_MIND_DURATION := ONE_MIND_FINISH_END+.15
const ONE_MIND_OPENING_DASH := 1.10
const FALL_DURATION := 1.65
const ROLL_DURATION := .95
const VAULT_DURATION := .95
const MORTAL_DRAW_SECOND := 1.25
var actor: Fighter
var hip_saya: Node3D
var sheathed_handle: Node3D
var preparing_slot := -1
var active_serial := -1
var active_art := ""
var pulse := 0
var elapsed := 0.0
var finish_queued := false
var finish_distance := 0.0
var opening_distance := 0.0
var back_blade: Node3D
var drawn_blade: Node3D
var presented_serial := -1
var presented_contacts := 0

func setup(fighter: Fighter) -> void:
	actor = fighter
	if actor.is_player:
		if actor.weapon_controller == null:
			actor.weapon_controller = BossWeaponController.new()
			actor.weapon_controller.setup(actor)
		build_carry()
	install_animations()

func build_carry() -> void:
	var visual := actor.base_character
	var back := visual.skeleton.get_node_or_null("ScabbardBack/BackScabbard") as Node3D
	if back != null:
		var blade: Node3D = load("res://assets/weapons/player/ashen_oath_blade.tscn").instantiate()
		blade.name = "StowedAshenOathBlade"
		back.add_child(blade)
		back_blade = blade
		blade.rotation.z = PI
		blade.position = Vector3(0,.70,0)
	# Attach to the visible character's pelvis, including its native scale and
	# bind correction, rather than letting the hidden driver rig carry the saya.
	var carry_rig := visual.skeleton
	var carry_bone := "pelvis"
	var samurai := visual.get_node_or_null("SamuraiSecondBase")
	if samurai != null:
		carry_rig = samurai.target
		carry_bone = carry_rig.get_bone_name(samurai.find("HIP_"))
	var socket := BoneAttachment3D.new()
	socket.name = "PlayerLeftHipSaya"
	socket.bone_name = carry_bone
	carry_rig.add_child(socket)
	hip_saya = load("res://assets/weapons/player/empty_hip_scabbard.tscn").instantiate()
	hip_saya.name = "EmptyLeftHipSheath"
	socket.add_child(hip_saya)
	var rest_world := carry_rig.global_transform * carry_rig.get_bone_global_pose(carry_rig.find_bone(carry_bone))
	# Mouth sits at the left belt; the closed end trails backward, clear of
	# the thigh. The mesh's origin is its mouth and extends along negative Y.
	var desired := actor.visual.global_transform * Transform3D(Basis.from_euler(Vector3(-1.22,0,-.12)),Vector3(-.44,1.28,.02))
	hip_saya.transform = rest_world.affine_inverse()*desired
	sheathed_handle = load("res://assets/weapons/player/ashen_oath_blade.tscn").instantiate()
	sheathed_handle.name = "OneMindSheathedKatana"
	actor.katana_model.get_parent().add_child(sheathed_handle)
	sheathed_handle.rotation.z = 0
	sheathed_handle.position = Vector3(0,.20,0)
	sheathed_handle.get_node("ForgedCrimsonBlade").scale.y = .35
	sheathed_handle.hide()
	drawn_blade = load("res://assets/weapons/player/ashen_oath_blade.tscn").instantiate()
	drawn_blade.name = "MortalDrawHeldBlade"
	actor.katana_model.get_parent().add_child(drawn_blade)
	drawn_blade.position = Vector3(0,.20,0)
	drawn_blade.hide()

func pose(name_: String, duration: float, torso: Array, right: Array, left: Array, sword: Array, times: Array) -> void:
	var clip := actor.anim_player.get_animation("idle").duplicate(true) as Animation
	clip.length = duration
	clip.loop_mode = Animation.LOOP_NONE
	for data in [["UpperBody:rotation",torso],["UpperBody/RightArm:rotation",right],["UpperBody/LeftArm:rotation",left],["UpperBody/RightArm/SwordPivot:rotation",sword]]:
		var keys := []
		for index in range(times.size()): keys.append([times[index],data[1][index]])
		actor.replace_pose_track(clip,data[0],keys)
	actor.anim_player.get_animation_library("arsenal").add_animation(name_,clip)

func install_animations() -> void:
	var library := AnimationLibrary.new()
	actor.anim_player.add_animation_library("arsenal",library)
	pose("one_mind_hold",.45,[Vector3(-.12,1.05,0),Vector3(-.16,1.10,0)],[Vector3(-.4,.1,.7),Vector3(-.55,.1,.75)],[Vector3(-.7,-.2,-.6),Vector3(-.75,-.2,-.6)],[Vector3(0,.2,-.8),Vector3(0,.2,-.8)],[0.0,.45])
	library.get_animation("one_mind_hold").loop_mode = Animation.LOOP_LINEAR
	install_revised_motion()
	pose("mortal_draw",2.12,[Vector3(-.06,.30,0),Vector3(-.12,.65,-.06),Vector3(.14,.55,.04),Vector3(-.10,.55,0),Vector3(.12,.12,-.04),Vector3.ZERO],[Vector3(-1.3,0,-.2),Vector3(-.7,.4,-.3),Vector3(-.65,-.4,.1),Vector3(-1.1,-.3,.1),Vector3(-.6,.4,-.1),Vector3.ZERO],[Vector3(-.6,0,.2),Vector3(-.7,.2,.2),Vector3(-.6,-.3,.2),Vector3(-.9,-.2,.1),Vector3(-.6,.3,.1),Vector3.ZERO],[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO],[0.0,.43,.62,1.06,1.25,2.12])
	pose("dragon_flash",3.0,[Vector3(-.12,0,0),Vector3(-.20,.12,0),Vector3(.28,-.12,0),Vector3(.18,0,0),Vector3.ZERO],[Vector3(-1.4,0,-.1),Vector3(-1.6,0,-.1),Vector3(-.6,0,-.1),Vector3(-.5,0,-.1),Vector3.ZERO],[Vector3(-1.3,0,.1),Vector3(-1.5,0,.1),Vector3(-.6,0,.1),Vector3(-.5,0,.1),Vector3.ZERO],[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO],[0.0,.70,.96,1.20,3.0])
	var dragon_slash := library.get_animation("dragon_flash").duplicate(true) as Animation
	dragon_slash.length = 1.20
	dragon_slash.set_meta("impact_time",.96)
	library.add_animation("dragon_flash_slash",dragon_slash)
	pose("read_stance",.60,[Vector3(.05,-.25,0),Vector3(.12,-.3,0)],[Vector3(-.4,0,-.15),Vector3(-.7,0,-.1)],[Vector3(-.2,0,.1),Vector3(-.3,0,.1)],[Vector3(-.4,0,.5),Vector3(-.6,0,.6)],[0.0,.60])
	if actor.weapon_controller != null:
		for id in WEAPON_MOVES:
			var base: String = WEAPON_MOVES[id]
			var definition: Dictionary = SkillCatalog.ARTS[id]
			var profile := CombatRules.attack_profile(definition.attack)
			var original := actor.anim_player.get_animation("weapons/"+base)
			var copy := original.duplicate(true) as Animation
			copy.length = profile.startup+profile.recovery
			var old_impact: float = BossWeaponDefinitions.ATTACKS[base].startup
			for track in range(copy.get_track_count()):
				var keys := []
				for index in range(copy.track_get_key_count(track)): keys.append([copy.track_get_key_time(track,index),copy.track_get_key_value(track,index)])
				for index in range(copy.track_get_key_count(track)-1,-1,-1): copy.track_remove_key(track,index)
				for key in keys:
					var at: float = key[0]
					var mapped: float = at/old_impact*profile.startup if at <= old_impact else profile.startup+(at-old_impact)/(original.length-old_impact)*profile.recovery
					copy.track_insert_key(track,mapped,key[1])
			copy.set_meta("impact_time",profile.startup)
			if id == "spear_drive":
				# Two visible jabs; the second contact is synchronized with its damage pulse.
				for track in range(copy.get_track_count()):
					if str(copy.track_get_path(track)).begins_with("AdvancedWeaponControl:"):
						var contact = copy.value_track_interpolate(track,profile.startup)
						var drawn = copy.track_get_key_value(track,0)
						copy.track_insert_key(track,.72,drawn)
						copy.track_insert_key(track,.86,contact)
			library.add_animation(id,copy)

func install_recovery_animations() -> void:
	CombatRecoveryAnimations.install(actor)

func begin(id: String) -> void:
	active_art = id; pulse = 0; elapsed = 0; finish_queued = false; finish_distance = 0; opening_distance = 0
	if id == "mortal_draw":
		actor.start_attack("art_mortal_draw")
		active_serial = actor.attack_serial
		return
	if id == "one_mind":
		actor.art_preparing = true
		preparing_slot = actor.item_state().art_slots.find(id)
		actor.end_guard()
		actor.cancel_light_input()
		actor.anim_player.play("arsenal/one_mind_hold",.08)
		actor.journal.record("art_prepare",{"id":id})
		return
	var base: String = WEAPON_MOVES[id]
	actor.weapon_controller.select_weapon(SkillCatalog.ARTS[id].weapon)
	var profile := CombatRules.attack_profile(SkillCatalog.ARTS[id].attack)
	actor.start_attack(SkillCatalog.ARTS[id].attack,-1,{"weapon_attack":true,"profile":profile,"startup":profile.startup,"recovery":profile.recovery,"clip":"arsenal/"+id})
	actor.weapon_controller.active_id = base
	actor.weapon_controller.active_serial = actor.attack_serial
	active_serial = actor.attack_serial

func release(slot: int) -> bool:
	if not actor.art_preparing or slot != preparing_slot: return false
	actor.art_preparing = false
	actor.start_attack("art_one_mind")
	active_serial = actor.attack_serial
	pulse = 0; elapsed = 0
	actor.journal.record("art_release",{"id":"one_mind"})
	return actor.attack_left > 0

func cancel() -> void:
	actor.art_preparing = false
	preparing_slot = -1
	active_serial = -1
	active_art = ""
	finish_queued = false
	if actor.is_player and actor.weapon_controller != null: actor.weapon_controller.select_weapon("sword")
	if is_instance_valid(sheathed_handle): sheathed_handle.hide()
	if is_instance_valid(drawn_blade): drawn_blade.hide()
	if is_instance_valid(back_blade): back_blade.show()
	if is_instance_valid(actor.katana_model) and actor.is_player: actor.katana_model.show()

func step(delta: float) -> void:
	if actor.art_preparing:
		if actor.combat_locked or actor.hearts <= 0 or actor.stagger_left > 0 or actor.reaction_left > 0 or actor.special_hit_left > 0:
			cancel()
	sync_visuals()
	if active_serial != actor.attack_serial or actor.attack_left <= 0 or actor.combat_locked or actor.hearts <= 0:
		if not actor.art_preparing and not active_art.is_empty(): cancel()
		return
	elapsed += delta
	if active_art == "mortal_draw" and pulse == 0 and elapsed >= MORTAL_DRAW_SECOND:
		pulse = 1
		actor.hit_serial = -1
		actor.resolve_attack()
		actor.journal.record("art_pulse",{"id":active_art,"pulse":pulse})
	if active_art == "spear_drive" and elapsed < .52 and is_instance_valid(actor.opponent):
		var advance := actor.opponent.global_position-actor.global_position
		advance.y = 0
		var distance := advance.length()
		if distance > 3.0: actor.move_and_collide(advance.normalized()*minf(delta*2.8,distance-3.0))
	if active_art == "one_mind":
		if elapsed<=.20:opening_distance+=advance_art_dash(delta,ONE_MIND_OPENING_DASH,.20,opening_distance)
		var contacts := [ONE_MIND_BURST_START,ONE_MIND_BURST_START+.10,ONE_MIND_BURST_START+.20,ONE_MIND_BURST_START+.30,ONE_MIND_BURST_START+.40,ONE_MIND_BURST_END]
		while pulse < contacts.size() and elapsed >= contacts[pulse]:
			actor.hit_serial = -1
			actor.weapon_strike_profile = {"hp_min":12.0,"hp_max":15.0,"posture_min":17.0,"posture_max":20.0}
			actor.resolve_attack()
			actor.journal.record("art_pulse",{"id":active_art,"pulse":pulse})
			pulse += 1
			if actor.attack_left <= 0: break
		if finish_queued and elapsed >= ONE_MIND_FINISH_AT and actor.attack_left > 0:
			actor.attack_left = 0; actor.attack_done = true
			var profile := CombatRules.attack_profile("art_one_mind_finish")
			actor.start_attack("art_one_mind_finish",-1,{"weapon_attack":true,"profile":profile,"startup":profile.startup,"recovery":profile.recovery,"clip":"arsenal/one_mind_finish"})
			active_art = "one_mind_finish"; active_serial = actor.attack_serial; elapsed = 0; finish_distance = 0
			actor.journal.record("one_mind_finish_begin",{})
	elif active_art == "one_mind_finish" and elapsed <= .18:
		finish_distance+=advance_art_dash(delta,.95,.18,finish_distance)
	elif active_art == "spear_drive" and pulse == 0 and elapsed >= .86:
		pulse = 1
		actor.hit_serial = -1
		actor.resolve_attack()

func advance_art_dash(delta:float,limit:float,duration:float,traveled:float) -> float:
	var direction:=actor.attack_direction
	var distance:=minf(delta*limit/duration,limit-traveled)
	if is_instance_valid(actor.opponent):
		var offset:=actor.opponent.global_position-actor.global_position
		if absf(offset.dot(direction.cross(Vector3.UP)))<.9:distance=minf(distance,maxf(0,offset.dot(direction)-.95))
	var before:=actor.global_position
	actor.move_and_collide(direction*maxf(0,distance))
	return actor.global_position.distance_to(before)

func sync_visuals() -> void:
	if not actor.is_player: return
	var mode := "sword"
	var art := SkillCatalog.art_for_attack(actor.attack_kind)
	if actor.attack_left > 0 and art.has("weapon"): mode = art.weapon
	if actor.weapon_controller.mode != mode: actor.weapon_controller.select_weapon(mode)
	if actor.art_preparing: actor.katana_model.hide()
	elif mode == "sword": actor.katana_model.show()
	if is_instance_valid(sheathed_handle): sheathed_handle.visible = actor.art_preparing
	var drawing := actor.attack_left > 0 and actor.attack_kind == "art_mortal_draw" and actor.anim_player.current_animation_position >= .23 and actor.anim_player.current_animation_position < 1.90
	if is_instance_valid(drawn_blade): drawn_blade.visible = drawing
	if is_instance_valid(back_blade): back_blade.visible = not drawing
	if drawing: actor.katana_model.hide()
	# Snapshot-only peers present contacts; Fighter on the authority owns damage.
	if actor.network_replica and actor.attack_kind == "art_mortal_draw" and actor.attack_left > 0:
		if presented_serial != actor.attack_serial:
			presented_serial = actor.attack_serial; presented_contacts = 0
		var at := actor.anim_player.current_animation_position
		var contact := 2 if at >= MORTAL_DRAW_SECOND else (1 if at >= .62 else 0)
		if contact > presented_contacts:
			presented_contacts = contact
			CombatEffects.crimson_draw(actor.get_parent(),actor.global_position+Vector3.UP*1.5-actor.visual.global_basis.z*1.1,actor.visual.global_basis,contact==2)

func buffer_finish_input() -> bool:
	if active_art != "one_mind" or active_serial != actor.attack_serial or actor.attack_left <= 0: return false
	if elapsed >= ONE_MIND_BURST_START-.15 and elapsed <= ONE_MIND_FINISH_END+.0001 and not finish_queued:
		finish_queued = true
		actor.journal.record("one_mind_finish_queued",{"at":elapsed})
	return true # Do not turn an early tap into a normal queued attack/thrust.

func install_revised_motion() -> void:
	var times := [0.0,.16,.35,.58,1.50,1.65,1.75,1.85,1.95,2.05,2.15,2.35,ONE_MIND_DURATION]
	var torso := []; var right := []; var left := []; var sword := []
	for at in times:
		var side := -1.0 if int(round((at-ONE_MIND_BURST_START)*10))%2==0 else 1.0
		var twist := .65 if at < .35 else .30
		if at >= ONE_MIND_BURST_START: twist = .22*side
		if at >= 2.35: twist *= 1.0-smoothstep(2.35,ONE_MIND_DURATION,at)
		torso.append(Vector3(-.14 if at < .35 else -.06,twist,0))
		right.append(Vector3(-1.25 if at in [.35,.58,1.50] else -.65,.18*side,-.22*side))
		left.append(Vector3(-.70,-.10,.20)); sword.append(Vector3(-.35,.3*side,.55*side))
	pose("one_mind",ONE_MIND_DURATION,torso,right,left,sword,times)
	pose("one_mind_finish",.76,[Vector3(-.08,-.65,0),Vector3(-.06,.65,0),Vector3.ZERO],[Vector3(-.55,-.45,.25),Vector3(-.55,.65,-.35),Vector3(-.15,0,0)],[Vector3(-.65,-.30,.20),Vector3(-.60,.55,-.20),Vector3.ZERO],[Vector3(.15,-.9,.7),Vector3(.15,.9,-.7),Vector3.ZERO],[0.0,.24,.76])
	pose("father_vault",VAULT_DURATION,[Vector3(-.25,0,0),Vector3(.65,.12,0),Vector3(.40,-.12,0),Vector3(-.25,0,0),Vector3.ZERO],[Vector3(-.40,0,-.25),Vector3(-1.4,0,-.40),Vector3(-1.2,0,-.25),Vector3(-.55,0,-.20),Vector3(-.15,0,0)],[Vector3(-.5,0,.3),Vector3(-1.5,0,.45),Vector3(-1.3,0,.3),Vector3(-.65,0,.2),Vector3.ZERO],[Vector3(-.3,0,.25),Vector3(-.75,0,.15),Vector3(-.6,0,.10),Vector3(-.25,0,.3),Vector3.ZERO],[0.0,.18,.48,.78,.95])
	pose("father_backstab",1.70,[Vector3(-.18,-.25,0),Vector3(-.25,-.30,0),Vector3(.12,.20,0),Vector3(.06,.12,0),Vector3(-.14,-.15,0),Vector3.ZERO],[Vector3(-1.6,.15,-.25),Vector3(-1.8,.1,-.2),Vector3(-.85,0,-.12),Vector3(-.85,0,-.12),Vector3(-.45,.15,-.30),Vector3(-.15,0,0)],[Vector3(-.8,-.2,.25),Vector3(-.9,-.2,.25),Vector3(-.7,-.1,.15),Vector3(-.6,-.1,.15),Vector3(-.35,0,.2),Vector3.ZERO],[Vector3(.3,0,.20),Vector3(.4,0,.20),Vector3(-1.2,0,.1),Vector3(-1.2,0,.1),Vector3(-.3,0,.35),Vector3.ZERO],[0.0,.42,.60,.90,1.22,1.70])
	pose("prone",FALL_DURATION,[Vector3(-.15,0,.04),Vector3(-.40,0,.08),Vector3(-.20,0,0),Vector3.ZERO],[Vector3(-.5,0,-.1),Vector3(-1.1,0,-.3),Vector3(-.8,0,-.2),Vector3(-.25,0,-.3)],[Vector3(-.55,0,.2),Vector3(-1.25,0,.3),Vector3(-.9,0,.45),Vector3(-.30,0,.35)],[Vector3(-.5,0,.3),Vector3(-.8,0,.45),Vector3(-.4,0,.5),Vector3(-.3,0,.6)],[0.0,.45,.95,1.65])
	var fall := actor.anim_player.get_animation("arsenal/prone")
	actor.replace_pose_track(fall,":rotation:x",[[0.0,0.0],[.35,-.12],[.68,-.35],[1.15,-PI*.49],[1.65,-PI*.49]])
	var root_position := fall.find_track(NodePath("EditableLowPolyVisual/:position"),Animation.TYPE_VALUE)
	if root_position>=0: fall.remove_track(root_position)
	actor.animation_track(fall,":position:y",[[0.0,0.0],[.45,-.15],[.68,-.22],[1.15,.28],[1.65,.23]])
	var hold := fall.duplicate(true) as Animation
	for track in range(hold.get_track_count()):
		var value = hold.track_get_key_value(track,hold.track_get_key_count(track)-1)
		for key in range(hold.track_get_key_count(track)-1,-1,-1): hold.track_remove_key(track,key)
		hold.track_insert_key(track,0.0,value); hold.track_insert_key(track,1.0,value)
	hold.length = 1.0; hold.loop_mode = Animation.LOOP_LINEAR; actor.anim_player.get_animation_library("arsenal").add_animation("prone_hold",hold)
	for side in [-1,1]:
		var name_ := "prone_roll_left" if side<0 else "prone_roll_right"
		pose(name_,ROLL_DURATION,[Vector3.ZERO,Vector3(-.25,0,0),Vector3(-.4,0,0),Vector3.ZERO],[Vector3(-.6,0,-.25),Vector3(-.9,0,-.4),Vector3(-1.1,0,-.25),Vector3(-.15,0,0)],[Vector3(-.7,0,.3),Vector3(-1,0,.4),Vector3(-1.25,0,.2),Vector3.ZERO],[Vector3(-.3,0,.6),Vector3(-.6,0,.4),Vector3(-.5,0,.2),Vector3.ZERO],[0.0,.35,.65,.95])
		var roll := actor.anim_player.get_animation("arsenal/"+name_)
		actor.replace_pose_track(roll,":rotation:x",[[0.0,-PI*.49],[.48,-PI*.49],[.72,-.65],[.95,0.0]])
		actor.replace_pose_track(roll,":rotation:z",[[0.0,0.0],[.18,side*PI*.65],[.45,side*TAU],[.95,side*TAU]])
		root_position = roll.find_track(NodePath("EditableLowPolyVisual/:position"),Animation.TYPE_VALUE)
		if root_position>=0: roll.remove_track(root_position)
		actor.animation_track(roll,":position:y",[[0.0,.23],[.18,.42],[.45,.30],[.7,.12],[.95,0.0]])
	# Front/back recoveries use a tucked shoulder roll. Fighter turns this
	# lateral rolling axis across the requested travel, including diagonals.
	for variant in ["forward","backward"]:
		var from := "prone_roll_right" if variant == "forward" else "prone_roll_left"
		var directional := actor.anim_player.get_animation("arsenal/"+from).duplicate(true) as Animation
		actor.anim_player.get_animation_library("arsenal").add_animation("prone_roll_"+variant,directional)
