class_name BossMoveEffects
extends Node3D

var actor: Fighter
var entries: Array[Dictionary] = []
var ghosts: Array[Node3D] = []
var age := 0.0
var ring_gaps := false
var melee_tell: MeshInstance3D
var storm_charge: MeshInstance3D

func clear() -> void:
	if is_instance_valid(storm_charge): storm_charge.queue_free()
	storm_charge = null
	if is_instance_valid(melee_tell): melee_tell.queue_free()
	melee_tell = null
	for entry in entries:
		if is_instance_valid(entry.mesh): entry.mesh.queue_free()
	entries.clear()
	for ghost in ghosts:
		if is_instance_valid(ghost): ghost.queue_free()
	ghosts.clear()

func grounded(point: Vector3) -> Variant:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 3, point - Vector3.UP * 4, 1, [actor.get_rid(), actor.opponent.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position + Vector3.UP * 0.045 if not hit.is_empty() else null

func marker(point: Vector3, size: Vector3, color: Color, ring := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	if ring:
		var shape := TorusMesh.new()
		shape.inner_radius = size.x * 0.5
		shape.outer_radius = size.x
		shape.rings = 32
		shape.ring_segments = 8
		mesh.mesh = shape
		mesh.scale.y = 0.025
	else:
		var shape := BoxMesh.new()
		shape.size = size
		mesh.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.top_level = true
	mesh.global_position = point
	return mesh

func begin(step: Dictionary) -> float:
	clear()
	age = 0
	ring_gaps = bool(step.get("gaps", false))
	var kind: String = step.effect
	var tell := maxf(float(step.get("tell", 0.8)), 0.6)
	if step.get("pose","") == "dragon_release": tell = maxf(.01,float(step.tell))
	var count := int(step.get("count", 1))
	var interval := float(step.get("interval",.25))
	var target := actor.opponent.global_position
	var emission_origin := actor.global_position
	if step.has("at") and kind == "projectiles":
		emission_origin = actor.visual.to_global(Vector3(.1,1.7,-1.5) if step.get("pose","") == "wind" else Vector3(.3,1.6,-.3))
	var forward := (target - emission_origin).normalized()
	forward.y = 0
	forward = forward.normalized()
	var side := Vector3(-forward.z,0,forward.x)
	var warning: String = step.get("warning", "")
	if actor.ai_style=="oath" and warning=="lightning":
		storm_charge = CombatEffects.reference_storm_charge(actor.visual.get_node("OathWeaponControl"),tell)
	actor.attack_kind = warning if warning != "" else "wind_bolt"
	actor.attack_serial += 1
	actor.journal.record("attack", {"kind":kind, "serial":actor.attack_serial, "effect":true})
	actor.attack_done = true
	actor.scripted_effect_active = true
	actor.attack_left = tell + 2.0
	actor.attack_impact_left = tell
	actor.end_guard()
	actor.anim_player.play("heavy", 0.08, actor.anim_player.get_animation("heavy").length / tell)
	if step.get("pose","") == "dragon_flash":
		actor.anim_player.play("arsenal/dragon_flash",.08)
		actor.visual.rotation.y = atan2(-forward.x,-forward.z)
	if step.get("pose","") == "dragon_release":
		actor.anim_player.play("arsenal/dragon_flash",.04)
		actor.anim_player.seek(1.20,true)
		actor.visual.rotation.y = atan2(-forward.x,-forward.z)
	actor.attack_started.emit(actor, actor.attack_kind)
	CombatEffects.weapon_glint(actor.presentation_weapon())
	CombatAudio.play("perilous_warning" if warning != "" else "thrust", -5)
	if kind == "decoys":
		for index in range(count):
			var point = grounded(actor.global_position + side * (2.0 if index % 2 == 0 else -2.0))
			if point == null: continue
			# Copy only the rendered hierarchy: no Fighter, collision, AI, audio or scripts.
			var ghost := actor.visual.duplicate(0) as Node3D
			add_child(ghost)
			ghost.top_level = true
			ghost.global_position = point
			ghost.global_rotation = actor.visual.global_rotation
			create_tween().tween_property(ghost, "global_position", point + forward * 0.6, 1.0)
			for mesh in ghost.find_children("*", "MeshInstance3D", true, false):
				var material := StandardMaterial3D.new()
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.albedo_color = Color(0.6,0.8,1,0.22)
				if mesh.mesh == null: continue
				mesh.material_override = material
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghosts.append(ghost)
		return tell
	for index in range(count):
		var point := target
		var size := Vector3(1.8,0.035,1.8)
		if kind == "projectiles":
			var lane_length := float(step.get("speed",7.0))*float(step.get("life",1.8)) if step.has("speed") else 5.0
			var spread := 0.0 if step.get("same_lane",false) else (float(index)-float(count-1)*.5)*.7
			point = emission_origin + forward * lane_length*.5 + side * spread
			size = Vector3(0.3,0.035,lane_length)
		elif kind == "lanes":
			point = target + side * (float(index) - float(count-1)*0.5) * 2.5
			size = Vector3(0.75,0.035,7)
		elif kind == "ring":
			point = actor.global_position
			size = Vector3(3.5,0.035,3.5)
		elif kind == "relocate": point = actor.global_position + side * (2.2 if actor.rng.randf() > 0.5 else -2.2)
		elif count > 1: point += side * (index - (count-1)*0.5) * 2.6
		var ground = grounded(point)
		if ground == null: continue
		var sight := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP, ground+Vector3.UP, 1, [actor.get_rid(),actor.opponent.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(sight).is_empty(): continue
		var visual := marker(ground,size,Color(1,0.22,0.12,0.55) if warning != "" else Color(0.75,0.9,1,0.5),kind=="ring")
		if step.get("vfx","")=="oath_bullet":
			(visual.material_override as StandardMaterial3D).albedo_color.a = 0 # Aim is told by gun/stance, not a wind lane.
		if step.get("storm",false): (visual.material_override as StandardMaterial3D).albedo_color = Color(1,.65,.25,.18)
		visual.rotation.y = atan2(-forward.x,-forward.z)
		if ring_gaps and kind == "ring":
			(visual.material_override as StandardMaterial3D).albedo_color.a = 0
			for segment in range(24):
				var angle := TAU * segment / 24.0
				if absf(sin(angle)) < 0.4: continue
				var tile := marker(ground + Vector3(cos(angle),0,sin(angle))*2.6, Vector3(0.7,0.035,1.65), Color(1,0.25,0.1,0.65))
				tile.rotation.y = -angle + PI/2
				tile.reparent(visual, true)
		entries.append({"mesh": visual, "kind": kind, "tell": tell + index*interval, "time": 0.0, "active": false, "forward": forward, "size": size, "warning": warning, "index": index, "count": count,"origin":actor.global_position,"speed":float(step.get("speed",7.0)),"life":float(step.get("life",1.8)),"same_lane":bool(step.get("same_lane",false)),"sequence_id":actor.attack_serial})
		entries.back()["lock_origin"] = step.has("at")
		entries.back()["vfx"] = step.get("vfx","")
		entries.back()["origin"] = emission_origin
	return tell + (count-1)*interval + (float(step.get("life",1.8)) if kind == "projectiles" else 0.25)

func busy() -> bool:
	return not entries.is_empty()

func show_melee_tell(kind: String) -> void:
	if kind not in ["thrust", "sweep", "grab"]: return
	if is_instance_valid(melee_tell): melee_tell.queue_free()
	var forward := -actor.visual.global_basis.z
	var reach := float(actor.active_attack_profile().reach)
	var point = grounded(actor.global_position + forward * reach * 0.5)
	if point == null: return
	melee_tell = marker(point, Vector3(0.65 if kind == "thrust" else 2.0,0.035,reach), Color(1,0.16,0.12,0.35))
	if actor.ai_style == "oath": (melee_tell.mesh as BoxMesh).size.x = float(actor.active_attack_profile().get("width",2.0))
	melee_tell.rotation.y = actor.visual.global_rotation.y

func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(actor.opponent): clear(); return
	if actor.hearts <= 0 or actor.opponent.hearts <= 0 or actor.combat_locked or actor.phase_transition_left > 0 or actor.stagger_left > 0 or actor.reaction_left > 0:
		clear()
		return
	if is_instance_valid(melee_tell) and (actor.attack_done or actor.attack_left <= 0):
		melee_tell.queue_free()
		melee_tell = null
	age += delta
	if age > 1.25:
		for ghost in ghosts:
			if is_instance_valid(ghost): ghost.queue_free()
		ghosts.clear()
	for index in range(entries.size()-1,-1,-1):
		var entry: Dictionary = entries[index]
		entry.time += delta
		if entry.time < entry.tell: continue
		var mesh: MeshInstance3D = entry.mesh
		var victim := actor.opponent
		if entry.kind == "relocate":
			var destination := mesh.global_position
			var ray := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP, destination+Vector3.UP,1,[actor.get_rid(),victim.get_rid()])
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and destination.distance_to(victim.global_position)>1.5:
				actor.global_position = destination
				actor.velocity = Vector3.ZERO
				actor.base_character.pose_driver.reset_blend()
			mesh.queue_free(); entries.remove_at(index); continue
		if entry.kind == "smoke":
			mesh.scale.y = 25
			if entry.time < entry.tell + 0.6: continue
			mesh.queue_free(); entries.remove_at(index); continue
		var hit := false
		if entry.kind == "projectiles":
			if not entry.active:
				entry.active = true
				var spread: float = 0.0 if entry.same_lane else ((entry.index - (entry.count-1)*0.5)*0.7)
				var origin: Vector3 = entry.origin if entry.lock_origin else actor.global_position
				if entry.vfx=="oath_bullet" and actor.has_node("OathEquipment"):
					origin = actor.get_node("OathEquipment").gun_muzzle()
				mesh.global_position = origin + (Vector3.ZERO if entry.lock_origin else Vector3.UP*1.1) + Vector3(-entry.forward.z,0,entry.forward.x) * spread
				actor.journal.record("projectile_spawn", {"shot":entry.index,"sequence":entry.sequence_id,"at":entry.time,"scheduled":entry.tell})
				if entry.lock_origin: CombatAudio.play("thrust",-12,1.2)
				(mesh.mesh as BoxMesh).size = Vector3(0.25,0.2,0.6)
				if entry.vfx=="oath_bullet":
					(mesh.mesh as BoxMesh).size = Vector3(.045,.045,.32)
					(mesh.material_override as StandardMaterial3D).albedo_color = Color(1,.82,.45,.9)
					CombatEffects.oath_muzzle_flash(actor.get_parent(),origin,entry.forward)
					CombatAudio.play("oath_gunshot",-4)
				if entry.vfx == "dragon_flash":
					(mesh.material_override as StandardMaterial3D).albedo_color.a = 0
					var wake := CombatEffects.wind_wake(mesh,entry.index)
					wake.rotation.y = 0
					CombatEffects.shockwave_release(get_parent(),actor.global_position+entry.forward*.7,actor.visual.global_basis,entry.index)
			var old := mesh.global_position
			var next: Vector3 = old + entry.forward * float(entry.speed) * delta
			var ray := PhysicsRayQueryParameters3D.create(old,next,1,[actor.get_rid(),victim.get_rid()])
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): mesh.queue_free(); entries.remove_at(index); continue
			var closest := Geometry3D.get_closest_point_to_segment(victim.global_position+Vector3.UP,old,next)
			hit = closest.distance_to(victim.global_position+Vector3.UP)<0.55
			if entry.lock_origin:
				var capsule := victim.hurt_volume.get_child(0).shape as CapsuleShape3D
				var scale := victim.hurt_volume.global_basis.get_scale()
				var radius := capsule.radius*maxf(scale.x,scale.z)
				var half_axis := maxf(0,capsule.height*scale.y*.5-radius)
				var center := victim.hurt_volume.global_position
				var points := Geometry3D.get_closest_points_between_segments(old,next,center-Vector3.UP*half_axis,center+Vector3.UP*half_axis)
				hit = points[0].distance_to(points[1]) <= radius+.15
			mesh.global_position = next
			if not hit and entry.time < entry.tell+float(entry.life): continue
		else:
			if actor.ai_style=="oath" and entry.warning=="lightning":
				CombatEffects.lightning_strike(actor.get_parent(),mesh.global_position)
				if is_instance_valid(storm_charge): storm_charge.queue_free()
				storm_charge = null
			var offset := mesh.global_transform.affine_inverse() * victim.global_position
			if entry.kind == "ring":
				var radius := Vector2(victim.global_position.x-mesh.global_position.x,victim.global_position.z-mesh.global_position.z).length()
				hit = radius >= 1.75 and radius <= 3.5 and victim.global_position.y-mesh.global_position.y < 1.0
			else: hit = absf(offset.x)<entry.size.x*0.5 and absf(offset.z)<entry.size.z*0.5 and victim.global_position.y-mesh.global_position.y<(4.5 if actor.ai_style=="oath" and entry.warning=="lightning" else 1.0)
		if hit and entry.kind == "ring" and ring_gaps:
			var radial := victim.global_position - mesh.global_position
			if absf(radial.z / maxf(Vector2(radial.x,radial.z).length(),0.001)) < 0.4: hit = false
		if hit:
			var origin := mesh.global_position + Vector3.UP
			var ray := PhysicsRayQueryParameters3D.create(origin,victim.global_position+Vector3.UP,1,[actor.get_rid(),victim.get_rid()])
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				var hit_kind: String = ("ring_burst" if entry.warning == "spin" else entry.warning) if entry.warning != "" else "wind_bolt"
				var damage := {"hp":35.0 if entry.kind=="projectiles" else 65.0,"posture":45.0 if entry.kind=="projectiles" else 75.0}
				if actor.ai_style=="oath" and hit_kind=="lightning":
					damage = LightningState.roll_damage(actor.rng)
				elif not actor.is_player and CombatRules.enemy_peril_health(hit_kind) != Vector2.ZERO:
					damage = CombatRules.roll_damage({"hp_min":damage.hp,"hp_max":damage.hp,"posture_min":damage.posture,"posture_max":damage.posture},actor.rng,hit_kind,true)
				if entry.kind == "projectiles":
					var steel := victim.blade_segment()
					damage["visual_contact"] = Geometry3D.get_closest_point_to_segment(mesh.global_position,steel[0],steel[1])
					if entry.vfx == "dragon_flash": damage["no_deflect_posture"] = true
				var result := victim.receive_attack(damage,hit_kind,actor)
				actor.struck.emit(victim,result)
				actor.journal.record("move_effect_hit",{"kind":entry.kind,"result":result,"shot":entry.index,"sequence":entry.sequence_id})
				# A counter may synchronously clear this move and its effects.
				if index >= entries.size() or entries[index] != entry: return
		# receive_attack emits the contact cue once. An expired projectile has
		# no impact; never manufacture a second deflection at its body centre.
		mesh.queue_free()
		entries.remove_at(index)
	if actor.ai_style == "oath" and entries.is_empty(): actor.scripted_effect_active = false
