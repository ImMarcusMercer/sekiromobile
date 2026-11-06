class_name CharacterDetail
extends RefCounted

static var mesh_cache := {}

static func shape(name_: String, size: Vector3) -> Dictionary:
	var kind := "rounded"
	if name_ in ["Face", "Head", "Hair", "Topknot", "Ear", "Nose", "Knuckle", "GripHand"]: kind = "sphere"
	elif "Sleeve" in name_ or "Forearm" in name_ or "Trouser" in name_ or name_ == "Neck": kind = "capsule"
	elif name_ in ["ChestArmor", "InnerTunic", "Sash", "Collar", "Headband"]: kind = "taper"
	var key := kind + str(size)
	if mesh_cache.has(key): return mesh_cache[key]
	var mesh: Mesh
	var scaling := Vector3.ONE
	if kind == "sphere":
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1
		sphere.radial_segments = 20
		sphere.rings = 12
		mesh = sphere
		scaling = size
	elif kind == "capsule":
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.24
		capsule.height = 1
		capsule.radial_segments = 16
		capsule.rings = 8
		mesh = capsule
		scaling = Vector3(size.x / 0.48, size.y, size.z / 0.48)
	elif kind == "taper":
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.46
		cylinder.bottom_radius = 0.35 if name_ in ["ChestArmor", "InnerTunic"] else 0.46
		cylinder.height = 1
		cylinder.radial_segments = 24
		mesh = cylinder
		scaling = Vector3(size.x / 0.92, size.y, size.z / 0.92)
	else: mesh = beveled_box(size)
	var result := {"mesh": mesh, "scale": scaling}
	mesh_cache[key] = result
	return result

static func beveled_box(size: Vector3) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5
	var bevel := minf(0.055, minf(size.x, minf(size.y, size.z)) * 0.22)
	var inner := half - Vector3.ONE * bevel
	for axes in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]:
		var normal: Vector3 = axes[0]
		var u: Vector3 = axes[1]
		var v: Vector3 = axes[2]
		var extent_u := u.abs().dot(half)
		var extent_v := v.abs().dot(half)
		var coords_u := [-extent_u, -extent_u + bevel, 0.0, extent_u - bevel, extent_u]
		var coords_v := [-extent_v, -extent_v + bevel, 0.0, extent_v - bevel, extent_v]
		for x in range(4):
			for y in range(4):
				for corner in [Vector2i(x, y), Vector2i(x, y + 1), Vector2i(x + 1, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
					var raw := normal * normal.abs().dot(half) + u * float(coords_u[corner.x]) + v * float(coords_v[corner.y])
					var center := raw.clamp(-inner, inner)
					var rounded_normal := (raw - center).normalized()
					surface.set_normal(rounded_normal)
					surface.set_uv(Vector2(corner) * 0.25)
					surface.add_vertex(center + rounded_normal * bevel)
	surface.index()
	return surface.commit()

static func add_details(fighter: Fighter, body: Node3D, cloth: Color, dark: Color, skin: Color) -> void:
	for side in [-1.0, 1.0]:
		fighter.part(body, "Ear", Vector3(0.09, 0.16, 0.10), Vector3(side * 0.19, 1.04, 0), skin)
		fighter.part(body, "EyeWhite", Vector3(0.095, 0.035, 0.025), Vector3(side * 0.085, 1.075, -0.171), Color("#d6c7af"))
		fighter.part(body, "Eye", Vector3(0.035, 0.033, 0.027), Vector3(side * 0.085, 1.073, -0.187), Color("#171a1b"))
		var brow := fighter.part(body, "Brow", Vector3(0.11, 0.022, 0.035), Vector3(side * 0.085, 1.12, -0.176), dark)
		brow.rotation.z = side * -0.13
		for i in range(4):
			var lock := fighter.part(body, "HairLock", Vector3(0.05, 0.23, 0.1), Vector3(side * (0.10 + i * 0.022), 1.18, 0.10), dark)
			lock.rotation.x = 0.3
		for i in range(3):
			var row := fighter.part(body, "LacedArmor", Vector3(0.18, 0.035, 0.10), Vector3(side * 0.18, 0.42 + i * 0.12, -0.245), dark.lightened(0.1))
			row.rotation.z = side * 0.07
		var arm: Node3D = body.get_node("LeftArm" if side < 0 else "RightArm")
		if side < 0: fighter.part(arm, "GripHand", Vector3(0.16, 0.22, 0.14), Vector3(0, -0.79, 0), skin)
		for i in range(4): fighter.part(arm, "ArmWrap", Vector3(0.245, 0.025, 0.285), Vector3(0, -0.46 - i * 0.065, 0), Color("#a79b85"))
	fighter.part(body, "Nose", Vector3(0.07, 0.12, 0.10), Vector3(0, 1.03, -0.19), skin.lightened(0.04))
	fighter.part(body, "Mouth", Vector3(0.1, 0.018, 0.022), Vector3(0, 0.94, -0.166), Color("#754e43"))
	fighter.part(body, "ScarfFold", Vector3(0.48, 0.06, 0.13), Vector3(0, 0.77, -0.19), cloth.lightened(0.14))
	fighter.part(fighter.sword_pivot, "GripHand", Vector3(0.18, 0.18, 0.18), Vector3(0.02, 0.08, 0), skin)
