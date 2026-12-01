extends Node

var actor: Fighter
var polearm: Node3D
var sheathed_sword: Node3D
var stowed_polearm: Node3D
var mode := "sword"
var hip: BoneAttachment3D
var transition_elapsed := -1.0
var electrified := false
var storm_transition := false
var gun: Node3D
var stowed_gun: Node3D

static func ensure(fighter: Fighter) -> Node:
	if fighter.has_node("OathEquipment"): return fighter.get_node("OathEquipment")
	var equipment = load("res://scripts/oath_equipment.gd").new()
	equipment.name = "OathEquipment"
	equipment.actor = fighter
	fighter.add_child(equipment)
	equipment.setup()
	return equipment

func setup() -> void:
	var rig := actor.base_character.skeleton
	var control := Node3D.new()
	control.name = "OathWeaponControl"
	control.position = Vector3(.25,1.65,-.35)
	control.rotation.x = -PI*.25
	actor.visual.add_child(control)
	var mount := actor.katana_model.get_parent()
	polearm = load("res://assets/weapons/oath/last_oath_polearm.glb").instantiate()
	polearm.name = "LastOathPolearm"
	polearm.scale = Vector3.ONE*1.25
	mount.add_child(polearm)
	polearm.hide()
	gun = load("res://assets/weapons/oath/stormlock_sidearm.glb").instantiate()
	gun.rotation.y = PI; gun.position = Vector3(0,.02,.10)
	gun.name = "StormlockSidearm"; mount.add_child(gun); gun.hide()
	var gun_socket := actor.base_character.socket("OathSidearmHip","pelvis")
	stowed_gun = load("res://assets/weapons/oath/stormlock_sidearm.glb").instantiate()
	gun_socket.add_child(stowed_gun)
	var pelvis_rest := rig.global_transform*rig.get_bone_global_rest(rig.find_bone("pelvis"))
	stowed_gun.transform = pelvis_rest.affine_inverse()*actor.visual.global_transform*Transform3D(Basis(Vector3.RIGHT,PI)*Basis(Vector3.UP,PI),Vector3(.42,1.18,.15))
	stowed_gun.hide()
	var back := actor.base_character.socket("OathPolearmBack","spine_03")
	stowed_polearm = load("res://assets/weapons/oath/last_oath_polearm.glb").instantiate()
	back.add_child(stowed_polearm)
	var back_rest := rig.global_transform * rig.get_bone_global_rest(rig.find_bone("spine_03"))
	var stow_pose := actor.visual.global_transform * Transform3D(Basis(Vector3.BACK,.65).scaled(Vector3.ONE*1.25),Vector3(.32,1.3,.30))
	stowed_polearm.transform = back_rest.affine_inverse()*stow_pose
	stowed_polearm.hide()
	hip = actor.base_character.socket("OathLeftHip", "pelvis")
	var sheath := rig.get_node_or_null("ScabbardBack/BackScabbard") as Node3D
	if sheath != null:
		sheath.reparent(hip)
		var rest_world := rig.global_transform * rig.get_bone_global_rest(rig.find_bone("pelvis"))
		var sheath_y := Vector3(.55,.35,-.76).normalized()
		var sheath_x := Vector3.UP.cross(sheath_y).normalized()
		var desired := actor.visual.global_transform * Transform3D(Basis(sheath_x,sheath_y,sheath_x.cross(sheath_y)),Vector3(-.554,1.212,.467))
		sheath.transform = rest_world.affine_inverse() * desired
		var secondary: SecondaryMotion = actor.base_character.get_meta("secondary_motion",null)
		if secondary != null:
			for entry in secondary.parts:
				if entry.node == sheath: entry.rest = sheath.transform
		sheathed_sword = Fighter.KATANA.instantiate()
		sheathed_sword.name = "SheathedOathSword"
		sheath.add_child(sheathed_sword)
		# Align the imported katana's +X blade with the sheath's +Y axis.
		sheathed_sword.rotation = Vector3(0,deg_to_rad(70),-PI*.5)
		sheathed_sword.scale = Vector3.ONE*1.6
		sheathed_sword.position = Vector3(.02,.368,-.055)
		# Retain the licensed model's hilt/guard without rendering a second
		# exposed blade through the sheath. Never mutate the shared source mesh.
		for mesh in sheathed_sword.find_children("*","MeshInstance3D",true,false):
			var hilt := ArrayMesh.new()
			for surface in range(mesh.mesh.get_surface_count()):
				var arrays: Array = mesh.mesh.surface_get_arrays(surface)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var kept := PackedInt32Array()
				for face in range(0,indices.size(),3):
					if (points[indices[face]].x+points[indices[face+1]].x+points[indices[face+2]].x)/3.0 < .035:
						kept.append_array(indices.slice(face,face+3))
				if kept.is_empty(): continue
				arrays[Mesh.ARRAY_INDEX] = kept
				hilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},mesh.mesh.surface_get_format(surface))
				hilt.surface_set_material(hilt.get_surface_count()-1,mesh.get_active_material(surface))
			mesh.mesh = hilt
		sheathed_sword.hide()

func select_weapon(value: String) -> void:
	mode = value
	actor.katana_model.visible = value == "sword"
	polearm.visible = value == "polearm"
	gun.visible = value == "gun"
	stowed_gun.visible = BossMovesets.phase(actor)==2 and value!="gun"
	stowed_polearm.visible = BossMovesets.phase(actor)==2 and value != "polearm"
	if is_instance_valid(sheathed_sword): sheathed_sword.visible = value in ["sheathed","polearm","gun","equip_reach"]

func gun_muzzle() -> Vector3:
	return gun.to_global(Vector3(0,.66,0))

func start_transition(storm := false) -> void:
	preload("res://scripts/oath_animations.gd").install(actor)
	transition_elapsed = 0.0
	storm_transition = storm
	select_weapon("polearm" if storm else "sword")
	set_electric(storm)
	actor.anim_player.play("oath/storm_awaken" if storm else "oath/equip", .10)

func step_transition() -> void:
	if transition_elapsed < 0: return
	transition_elapsed = 1.75-actor.phase_transition_left
	if storm_transition:
		select_weapon("polearm")
		if transition_elapsed>=1.75: transition_elapsed = -1
		return
	select_weapon("sword" if transition_elapsed < .35 else ("equip_reach" if transition_elapsed < .80 else "polearm"))
	if transition_elapsed >= 1.75: transition_elapsed = -1

func sheath_grip() -> Vector3:
	return sheathed_sword.to_global(Vector3(-.38,0,0)) if is_instance_valid(sheathed_sword) else hip.global_position

func sheath_mouth() -> Vector3:
	return sheathed_sword.get_parent().to_global(Vector3(0,.68,0)) if is_instance_valid(sheathed_sword) else hip.global_position

func sheath_basis() -> Basis:
	return sheathed_sword.get_parent().global_basis.orthonormalized() if is_instance_valid(sheathed_sword) else hip.global_basis.orthonormalized()

func set_electric(value: bool) -> void:
	if value == electrified: return
	electrified = value
	var meshes := polearm.find_children("*","MeshInstance3D",true,false)
	if polearm is MeshInstance3D: meshes.append(polearm)
	for mesh in meshes:
		for surface in range(mesh.mesh.get_surface_count()):
			var source: Material = mesh.mesh.surface_get_material(surface)
			if not source is StandardMaterial3D or source.metallic < .75: continue
			if value:
				var charged := source.duplicate() as StandardMaterial3D
				charged.emission_enabled = true
				charged.emission = Color("83c9f2")
				charged.emission_energy_multiplier = 1.0
				mesh.set_surface_override_material(surface,charged)
			else: mesh.set_surface_override_material(surface,null)
