class_name BossWeaponController
extends RefCounted

var actor: Fighter
var control: Node3D
var models := {}
var mode := "sword"
var switching_to := ""
var switch_left := 0.0
var active_id := ""
var active_serial := -1
var followups: Array = []
var pending_id := ""
var previous_id := ""
var arrows: Array[Dictionary] = []
var next_bow := 0.0
var nocked: Node3D
var string_parts: Array[MeshInstance3D] = []
var contact_events := 0
var contact_poses := {}

func setup(fighter: Fighter) -> void:
	actor = fighter
	control = Node3D.new()
	control.name = "AdvancedWeaponControl"
	control.position = Vector3(.30,1.5,-.3)
	actor.visual.add_child(control)
	for weapon in ["hammer","bow","spear"]:
		var model := Node3D.new()
		model.name = weapon.capitalize()+"Prototype"
		control.add_child(model)
		models[weapon] = model
		model.hide()
		build_model(weapon, model)
	install_clips()
	if not actor.is_player and actor.ai_style in ["guardian","hunter"]: select_weapon("spear")
	elif not actor.is_player and actor.ai_style in ["colossus","warden","sentinel"]: select_weapon("hammer")

func part(parent: Node3D, shape: Mesh, point: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = point
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .55
	material.metallic = .65 if color == Color("#777d84") else 0.0
	node.material_override = material
	parent.add_child(node)
	return node

func bar(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.radial_segments = 8
	shape.height = from.distance_to(to)
	var node := part(parent,shape,(from+to)*.5,color)
	node.quaternion = Quaternion(Vector3.UP,(to-from).normalized())
	return node

func build_model(weapon: String, parent: Node3D) -> void:
	if weapon in ["hammer","spear"]:
		var path := "res://assets/weapons/player/"+("iron_mountain_hammer" if weapon == "hammer" else "reed_yari")+".tscn"
		parent.add_child(load(path).instantiate())
		return
	if weapon == "hammer":
		bar(parent,Vector3(-.25,0,0),Vector3(1.45,0,0),.045,Color("#49382c"))
		var head := BoxMesh.new()
		head.size = Vector3(.5,.65,.5)
		part(parent,head,Vector3(1.45,0,0),Color("#777d84"))
		for x in [-.16,-.08,0,.08,.16]: bar(parent,Vector3(x,-.05,0),Vector3(x,.05,0),.05,Color("#9f8062"))
	elif weapon == "spear":
		bar(parent,Vector3(-.8,0,0),Vector3(2.05,0,0),.032,Color("#49382c"))
		var tip := PrismMesh.new()
		tip.size = Vector3(.45,.18,.07)
		part(parent,tip,Vector3(2.2,0,0),Color("#777d84"))
		bar(parent,Vector3(1.88,-.14,0),Vector3(1.88,.14,0),.025,Color("#b39a65"))
	else:
		for i in range(10):
			var a := -1.35 + i*.27
			var b := a+.27
			bar(parent,Vector3(0,sin(a)*1.0,-cos(a)*.33),Vector3(0,sin(b)*1.0,-cos(b)*.33),.035,Color("#6e4832"))
		for _i in range(2): string_parts.append(bar(parent,Vector3(0,-.97,-.07),Vector3(0,0,.35),.007,Color("#d4c7aa")))
		nocked = make_arrow(parent)
		nocked.hide()

func make_arrow(parent: Node3D) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	bar(node,Vector3(0,0,.35),Vector3(0,0,-.5),.012,Color("#b69a68"))
	var head := PrismMesh.new()
	head.size = Vector3(.09,.06,.14)
	part(node,head,Vector3(0,0,-.51),Color("#777d84"))
	var feather := BoxMesh.new()
	feather.size = Vector3(.09,.025,.15)
	part(node,feather,Vector3(0,0,.27),Color("#e5dbbf"))
	return node

func select_weapon(value: String) -> void:
	if value != mode: clear_arrows()
	mode = value
	if value != "sword":
		control.position = Vector3(.15,1.55,-.5) if value == "bow" else Vector3(.3,1.5,-.3)
		control.rotation = Vector3.ZERO if value == "bow" else Vector3(0,PI*.5,-.15)
	for key in models: models[key].visible = key == value
	# Keep downloaded/native source weapons on the same existing mount contract.
	actor.katana_model.visible = value == "sword" and actor.ai_style != "colossus"
	actor.journal.record("weapon_equipped",{"weapon":value})

func switch_to(value: String, then_attack := "") -> void:
	if not actor.journal.can_act(actor): return
	cancel()
	switching_to = value
	pending_id = then_attack
	switch_left = float(BossWeaponDefinitions.TUNING.switch_duration)
	actor.end_guard()
	actor.anim_player.play("weapons/switch",.08)
	actor.journal.record("weapon_switch",{"from":mode,"to":value,"duration":switch_left})

func busy() -> bool:
	return switch_left > 0 or not active_id.is_empty()

func try_attack(distance: float) -> bool:
	if busy() or not actor.journal.can_act(actor): return false
	var weapon := "hammer" if actor.ai_style in ["colossus","warden","sentinel"] else ("spear" if actor.ai_style in ["guardian","hunter"] else "bow")
	if weapon == "bow" and (distance < 4.0 or distance > 12.0 or actor.journal.elapsed < next_bow):
		if mode != "sword": switch_to("sword"); return true
		return false
	var special := not CombatRules.warning_type(actor.ai_planned_attack).is_empty()
	var choices: Array[String] = []
	for id in BossWeaponDefinitions.ATTACKS:
		var attack: Dictionary = BossWeaponDefinitions.ATTACKS[id]
		if attack.weapon != weapon or id == "bow_follow": continue
		if special != not CombatRules.warning_type(attack.base).is_empty(): continue
		if distance > float(attack.range): continue
		choices.append(id)
	if choices.is_empty(): return false
	if choices.size() > 1: choices.erase(previous_id)
	var id := choices[actor.rng.randi_range(0,choices.size()-1)]
	if mode != weapon:
		switch_to(weapon,id)
		return true
	return begin(id)

func begin(id: String, chained := false) -> bool:
	if not BossWeaponDefinitions.ATTACKS.has(id) or not actor.journal.can_act(actor): return false
	var definition: Dictionary = BossWeaponDefinitions.ATTACKS[id]
	if mode != definition.weapon: return false
	active_id = id
	previous_id = id
	if not chained: followups = definition.get("follow",[]).duplicate()
	actor.start_attack(definition.base,-1,{"weapon_attack":true,"startup":definition.startup,"recovery":definition.recovery,"profile":BossWeaponDefinitions.profile(id),"clip":"weapons/"+id})
	if actor.attack_left <= 0:
		cancel()
		return false
	active_serial = actor.attack_serial
	actor.anim_player.advance(0)
	if definition.get("jump",false) and actor.is_on_floor(): actor.velocity.y = 5.0
	if mode == "bow": next_bow = actor.journal.elapsed + 4.0
	actor.journal.record("weapon_attack",{"id":id,"serial":active_serial,"startup":definition.startup,"recovery":definition.recovery})
	return true

func step(delta: float) -> void:
	control.visible = not actor.combat_locked and actor.hearts > 0
	if actor.hearts <= 0 or actor.combat_locked or actor.phase_transition_left > 0 or actor.stagger_left > 0 or actor.reaction_left > 0 or actor.special_hit_left > 0:
		cancel()
		return
	step_arrows(delta)
	if switch_left > 0:
		var before := switch_left
		switch_left = maxf(0,switch_left-delta)
		if before > .2 and switch_left <= .2: select_weapon(switching_to)
		if switch_left <= 0:
			var next := pending_id
			pending_id = ""
			switching_to = ""
			if not next.is_empty(): begin(next)
		return
	if active_id.is_empty(): return
	if actor.attack_serial != active_serial:
		cancel()
		return
	var definition: Dictionary = BossWeaponDefinitions.ATTACKS[active_id]
	var offset := actor.opponent.global_position-actor.global_position if is_instance_valid(actor.opponent) else Vector3.ZERO
	var direction := Vector2(offset.x,offset.z).normalized()
	actor.move_axis = EnemyBrain.steer(actor,direction * (-.65 if definition.get("retreat",false) else (.5 if definition.get("advance",false) else 0.0)))
	if mode == "bow": update_string()
	if actor.attack_left > 0: return
	active_id = ""
	if not followups.is_empty() and is_instance_valid(actor.opponent):
		var next: String = followups.pop_front()
		if offset.length() <= float(BossWeaponDefinitions.ATTACKS[next].range) and actor.opponent.hearts > 0:
			begin(next,true)
		else: followups.clear()

func update_string() -> void:
	var draw := clampf(1.0-actor.attack_impact_left/maxf(.001,float(BossWeaponDefinitions.ATTACKS[active_id].startup)),0,1)
	if actor.attack_done: draw = 0
	for i in range(2):
		var from := Vector3(0,.97 if i == 0 else -.97,-.07)
		var to := Vector3(0,0,.45*draw)
		var node := string_parts[i]
		node.position = (from+to)*.5
		node.quaternion = Quaternion(Vector3.UP,(to-from).normalized())
		(node.mesh as CylinderMesh).height = from.distance_to(to)
	nocked.visible = not actor.attack_done
	nocked.position.z = .45*draw

func launch_arrow() -> void:
	if not is_instance_valid(actor.opponent): return
	var node := make_arrow(actor)
	node.top_level = true
	node.global_position = control.global_position
	var direction := (actor.opponent.hurt_volume.global_position-node.global_position).normalized()
	if direction.length_squared() < .01: direction = -actor.visual.global_basis.z
	node.look_at(node.global_position+direction,Vector3.UP)
	arrows.append({"mesh":node,"direction":direction,"age":0.0,"serial":active_serial,"damage":CombatRules.roll_damage(actor.active_attack_profile(),actor.rng)})
	actor.journal.record("arrow_launch",{"serial":active_serial,"id":active_id})
	CombatAudio.play("thrust",-5,1.25)
	if is_instance_valid(nocked): nocked.hide()

func step_arrows(delta: float) -> void:
	if not is_instance_valid(actor.opponent): clear_arrows(); return
	for i in range(arrows.size()-1,-1,-1):
		if i >= arrows.size(): continue # A synchronous counter can clear the volley.
		var arrow: Dictionary = arrows[i]
		var node: Node3D = arrow.mesh
		var from := node.global_position
		var to: Vector3 = from+arrow.direction*float(BossWeaponDefinitions.TUNING.arrow_speed)*delta
		arrow.age += delta
		var wall := PhysicsRayQueryParameters3D.create(from,to,1,[actor.get_rid(),actor.opponent.get_rid()])
		if not actor.get_world_3d().direct_space_state.intersect_ray(wall).is_empty():
			node.queue_free(); arrows.remove_at(i); continue
		var victim := actor.opponent
		var shape := victim.hurt_volume.get_child(0).shape as CapsuleShape3D
		var scale := victim.hurt_volume.global_basis.get_scale()
		var radius := shape.radius*maxf(scale.x,scale.z)
		var axis := maxf(0,shape.height*scale.y*.5-radius)
		var center := victim.hurt_volume.global_position
		var closest := Geometry3D.get_closest_points_between_segments(from,to,center-Vector3.UP*axis,center+Vector3.UP*axis)
		node.global_position = to
		if closest[0].distance_to(closest[1]) <= radius+.04:
			# Remove before receive_attack: a counter may synchronously cancel us.
			arrows.remove_at(i)
			node.queue_free()
			var result := victim.receive_attack(arrow.damage,"wind_bolt",actor)
			actor.struck.emit(victim,result)
			actor.apply_strike_result(arrow.damage,result)
			actor.journal.record("arrow_impact",{"serial":arrow.serial,"result":result})
		elif arrow.age >= float(BossWeaponDefinitions.TUNING.arrow_life):
			node.queue_free(); arrows.remove_at(i)

func owns_contact() -> bool:
	return not active_id.is_empty() and active_serial == actor.attack_serial and mode == BossWeaponDefinitions.ATTACKS[active_id].weapon

func overlap(victim: Fighter) -> bool:
	# Sample the very short visible contact arc, never a whole windup sweep.
	var transform: Transform3D = actor.visual.global_transform * contact_poses[active_id]
	var points := PackedVector3Array([transform * Vector3(1.2 if mode == "hammer" else 1.85,0,0),transform * Vector3(1.7 if mode == "hammer" else 2.42,0,0)])
	var shape := victim.hurt_volume.get_child(0).shape as CapsuleShape3D
	var scale := victim.hurt_volume.global_basis.get_scale()
	var radius := shape.radius*maxf(scale.x,scale.z)
	var half_axis := maxf(0,shape.height*scale.y*.5-radius)
	var center := victim.hurt_volume.global_position
	var closest := Geometry3D.get_closest_points_between_segments(points[0],points[1],center-Vector3.UP*half_axis,center+Vector3.UP*half_axis)
	var weapon_radius := .34 if mode == "hammer" else .12
	actor.hit_volume.global_transform = Transform3D(transform.basis,(points[0]+points[1])*.5)
	if not actor.hit_shape.shape is BoxShape3D: actor.hit_shape.shape = BoxShape3D.new()
	(actor.hit_shape.shape as BoxShape3D).size = Vector3(points[0].distance_to(points[1])+weapon_radius*2,weapon_radius*2,weapon_radius*2)
	if closest[0].distance_to(closest[1]) > radius+weapon_radius: return false
	var ray := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP,closest[0],1,[actor.get_rid(),victim.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func segment() -> PackedVector3Array:
	return PackedVector3Array([control.to_global(Vector3(1.2 if mode == "hammer" else 1.85,0,0)),control.to_global(Vector3(1.7 if mode == "hammer" else 2.42,0,0))])

func clear_arrows() -> void:
	for arrow in arrows:
		if is_instance_valid(arrow.mesh): arrow.mesh.queue_free()
	arrows.clear()

func cancel() -> void:
	active_id = ""
	active_serial = -1
	followups.clear()
	pending_id = ""
	switch_left = 0
	switching_to = ""
	clear_arrows()
	if is_instance_valid(nocked): nocked.hide()
	if is_instance_valid(control) and mode != "sword":
		control.position = Vector3(.15,1.55,-.5) if mode == "bow" else Vector3(.3,1.5,-.3)
		control.rotation = Vector3.ZERO if mode == "bow" else Vector3(0,PI*.5,-.15)

func pose_active() -> bool:
	return mode != "sword" and actor.hearts > 0 and not actor.combat_locked

func right_grip() -> Vector3:
	if mode == "bow":
		return control.to_global(Vector3(0,0,nocked.position.z if is_instance_valid(nocked) and nocked.visible else .1))
	return control.global_position

func left_grip() -> Vector3:
	return control.to_global(Vector3.ZERO if mode == "bow" else Vector3(.42,0,0))

func install_clips() -> void:
	var source := "res://assets/characters/animations/boss_weapons.tres"
	if ResourceLoader.exists(source) and not actor.get_meta("generate_weapon_clips",false):
		var authored := (load(source) as AnimationLibrary).duplicate(true) as AnimationLibrary
		for id in BossWeaponDefinitions.ATTACKS:
			var clip := authored.get_animation(id)
			var at := float(BossWeaponDefinitions.ATTACKS[id].startup)
			var point := Vector3.ZERO
			var angles := Vector3.ZERO
			for track in range(clip.get_track_count()):
				var path := str(clip.track_get_path(track))
				if not path.contains("AdvancedWeaponControl:"): continue
				var key := clip.track_find_key(track,at,Animation.FIND_MODE_NEAREST)
				if path.ends_with(":position"): point = clip.track_get_key_value(track,key)
				elif path.ends_with(":rotation"): angles = clip.track_get_key_value(track,key)
			contact_poses[id] = Transform3D(Basis.from_euler(angles),point)
		actor.anim_player.add_animation_library("weapons",authored)
		return
	var library := AnimationLibrary.new()
	for id in BossWeaponDefinitions.ATTACKS:
		var definition: Dictionary = BossWeaponDefinitions.ATTACKS[id]
		var startup := float(definition.startup)
		var duration := startup+float(definition.recovery)
		var times := [0.0,startup*.3,startup-.12,startup,startup+minf(.20,float(definition.recovery)*.5),duration]
		var idle := Vector3(.3,1.5,-.3)
		var windup := Vector3(.2,2.25,-.05)
		var contact := Vector3(.15,1.05,-.55)
		var rotations := [Vector3(0,PI*.5,-.15),Vector3(0,PI*.5,1.2),Vector3(0,PI*.5,1.2),Vector3(0,PI*.5,-.10),Vector3(0,PI*.5,-.45),Vector3(0,PI*.5,-.15)]
		if definition.pose in ["thrust","swing","sweep"]:
			windup = Vector3(.35,1.5,.15)
			contact = Vector3(.18,.45 if definition.pose == "sweep" else 1.5,-.7)
			rotations = [Vector3(0,PI*.5,0),Vector3(0,.1 if definition.pose != "thrust" else PI*.5,0),Vector3(0,.1 if definition.pose != "thrust" else PI*.5,0),Vector3(0,PI*.5,0),Vector3(0,2.4 if definition.pose != "thrust" else PI*.5,0),Vector3(0,PI*.5,0)]
		if definition.weapon == "bow":
			idle = Vector3(.15,1.55,-.5); windup = idle; contact = idle
			rotations = [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
		var clip := Animation.new()
		clip.length = duration
		var positions := [idle,windup,windup,contact,contact+Vector3(0,-.05,.1),idle]
		contact_poses[id] = Transform3D(Basis.from_euler(rotations[3]),contact)
		for path in ["AdvancedWeaponControl:position","AdvancedWeaponControl:rotation","UpperBody:rotation"]:
			var keys: Array = []
			for i in range(times.size()):
				var value: Vector3 = positions[i] if path.ends_with(":position") else (rotations[i] if path.begins_with("Advanced") else Vector3(-.1 if i in [1,2] else (.24 if i in [3,4] else 0),0,0))
				keys.append([times[i],value])
			actor.animation_builder.animation_track(clip,path,keys)
		library.add_animation(id,clip)
	var swap := Animation.new()
	swap.length = float(BossWeaponDefinitions.TUNING.switch_duration)
	actor.animation_builder.animation_track(swap,"UpperBody/RightArm:rotation",[[0,Vector3.ZERO],[.2,Vector3(.2,-.5,-.4)],[.4,Vector3.ZERO]])
	library.add_animation("switch",swap)
	actor.anim_player.add_animation_library("weapons",library)
