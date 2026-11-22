class_name SecondaryMotion
extends Node

# Presentation-only damped motion. No physics bodies, collision or combat state.
const CLOTH_SHADER = preload("res://assets/characters/clothing/secondary_cloth.gdshader")
var actor: Fighter
var parts: Array[Dictionary] = []
var fabrics: Array[ShaderMaterial] = []
var cloth_rigs: Array[Skeleton3D] = []
var bend := Vector2.ZERO
var previous_velocity := Vector3.ZERO
var previous_position := Vector3.ZERO
var phase := 0.0

func setup(owner_: Fighter) -> void:
	actor = owner_
	previous_position = actor.global_position
	actor.base_character.set_meta("secondary_motion", self)

func add_part(part: Node3D, strength: float) -> void:
	parts.append({"node": part, "rest": part.transform, "strength": strength})

func add_cloth(mesh: MeshInstance3D) -> void:
	var source := mesh.get_active_material(0) as StandardMaterial3D
	if source == null: return
	if mesh.mesh is ArrayMesh and mesh.mesh.get_surface_count() == 1:
		var arrays := mesh.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		if vertices.size() == uv.size() and vertices.size() > 0:
			var rig := Skeleton3D.new()
			rig.name = "MantleMotionRig"
			mesh.get_parent().add_child(rig, true)
			var length := maxf(mesh.mesh.get_aabb().size.y, 0.1)
			var skin := Skin.new()
			for index in range(3):
				rig.add_bone("Hem" + str(index))
				if index > 0: rig.set_bone_parent(index, index - 1)
				rig.set_bone_rest(index, Transform3D(Basis.IDENTITY, Vector3(0, -length * 0.5 if index > 0 else 0.0, 0)))
				skin.add_bind(index, rig.get_bone_global_rest(index).affine_inverse())
			var bones := PackedInt32Array()
			var weights := PackedFloat32Array()
			for point in uv:
				var coordinate := clampf(point.y * 2.0, 0.0, 2.0)
				var first := mini(1, floori(coordinate))
				var weight := smoothstep(0.0, 1.0, coordinate - float(first))
				bones.append_array(PackedInt32Array([first, first + 1, 0, 0]))
				weights.append_array(PackedFloat32Array([1.0 - weight, weight, 0.0, 0.0]))
			arrays[Mesh.ARRAY_BONES] = bones
			arrays[Mesh.ARRAY_WEIGHTS] = weights
			var flexible := ArrayMesh.new()
			flexible.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			flexible.surface_set_material(0, source)
			mesh.mesh = flexible
			mesh.skin = skin
			mesh.skeleton = mesh.get_path_to(rig)
			cloth_rigs.append(rig)
			return
	var material := ShaderMaterial.new()
	material.shader = CLOTH_SHADER
	material.set_shader_parameter("cloth_color", source.albedo_color)
	mesh.material_override = material
	fabrics.append(material)

func reset_motion() -> void:
	bend = Vector2.ZERO
	previous_velocity = Vector3.ZERO
	previous_position = actor.global_position
	phase = 0.0
	for entry in parts:
		if is_instance_valid(entry.node): entry.node.transform = entry.rest
	for rig in cloth_rigs:
		if is_instance_valid(rig): rig.reset_bone_poses()
	for material in fabrics:
		material.set_shader_parameter("bend", Vector2.ZERO)
		material.set_shader_parameter("phase", 0.0)

func _process(delta: float) -> void:
	if not is_instance_valid(actor): return
	if actor.global_position.distance_to(previous_position) > 2.0: reset_motion()
	previous_position = actor.global_position
	var dt := minf(delta, 0.05)
	var velocity := actor.visual.global_basis.inverse() * actor.velocity
	var acceleration := (velocity - previous_velocity) / maxf(dt, 0.001)
	previous_velocity = velocity
	var reduced := bool(GamePreferences.current().data.get("reduced_motion", false))
	var low := str(GamePreferences.current().data.get("graphics_preset", "high")) == "low"
	var amount := 0.0 if reduced else (0.45 if low else 1.0)
	var target := Vector2(clampf(velocity.z * 0.008 + acceleration.z * 0.0005, -0.12, 0.12), clampf(-velocity.x * 0.008 - acceleration.x * 0.0005, -0.10, 0.10)) * amount
	bend = bend.lerp(target, 1.0 - exp(-8.0 * dt))
	phase += dt * 3.0
	for entry in parts:
		if not is_instance_valid(entry.node): continue
		var rest: Transform3D = entry.rest
		entry.node.transform = rest * Transform3D(Basis.from_euler(Vector3(bend.x, 0, bend.y) * float(entry.strength)), Vector3.ZERO)
	for rig in cloth_rigs:
		if not is_instance_valid(rig): continue
		for index in [1, 2]:
			rig.set_bone_pose_position(index, rig.get_bone_rest(index).origin)
			# The seam stays fixed; the hem bends outward within bounded angles.
			var flutter := (sin(phase - index * 0.5) + 1.0) * 0.006 * amount
			rig.set_bone_pose_rotation(index, Quaternion.from_euler(Vector3(-absf(bend.x) * 0.6 - flutter, 0, bend.y * 0.35)))
			# Constrain the representative back hem against the actor's floor
			# plane. Bounded compression avoids stretching the cape on collapse.
			var pose := rig.get_bone_global_pose(index)
			var hem := rig.to_global(pose * Vector3(0, 0, 0.28))
			var penetration := actor.global_position.y + 0.035 - hem.y
			if penetration > 0:
				var parent_world := rig.global_transform * rig.get_bone_global_pose(index - 1)
				var lift := parent_world.basis.inverse() * Vector3.UP * penetration
				var rest := rig.get_bone_rest(index).origin
				rig.set_bone_pose_position(index, rest + lift.limit_length(rest.length() * 0.8))
	for material in fabrics:
		material.set_shader_parameter("bend", bend)
		material.set_shader_parameter("phase", phase)
		material.set_shader_parameter("motion_amount", amount)
