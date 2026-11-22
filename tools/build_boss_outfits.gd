extends SceneTree

func mesh(parent: Node3D, name_: String, geometry: Mesh, point: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name_
	node.mesh = geometry
	node.material_override = material
	node.position = point
	parent.add_child(node)
	return node

func material(color: Color, metallic := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = metallic
	result.roughness = 0.4 if metallic > 0 else 0.9
	return result

func own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		own(child, root)

func _initialize() -> void:
	var profiles := {
		"warden": ["#59423b", "#ad8652", 0], "storm": ["#34556a", "#b6c5cd", 1],
		"illusion": ["#594267", "#c2af88", 2], "colossus": ["#505d3d", "#777764", 0],
		"mist": ["#7b8995", "#cac7b7", 2], "father": ["#463e51", "#9b7757", 1],
		"guardian": ["#393f48", "#a78d64", 0], "dragon": ["#7caaa2", "#e2d9af", 2],
		"oath": ["#5a292e", "#cbbf9c", 0], "veil": ["#73577f", "#cfb7d1", 2],
		"memory": ["#344763", "#adb9c9", 1], "demon": ["#8a3727", "#503d33", 0],
	}
	DirAccess.make_dir_recursive_absolute("res://assets/characters/clothing/bosses")
	for style in profiles:
		var profile: Array = profiles[style]
		var root := Node3D.new()
		root.name = "BossOutfit"
		root.set_meta("coat_tint", Color(profile[0]))
		var cloth := material(Color(profile[0]))
		var trim := material(Color(profile[1]), 0.55)
		var chest := Node3D.new()
		chest.name = "Mantle"
		chest.set_meta("bone", "spine_03")
		chest.set_meta("mount_position", Vector3(0, 1.8, 0.12))
		root.add_child(chest)
		# Layered shoulder plates follow the chest rather than clipping through hands.
		for side in [-1.0, 1.0]:
			for layer in range(3 if profile[2] == 0 else 2):
				var shape := CharacterDetail.shape("ShoulderPlate", Vector3(0.28,0.09,0.42))
				var plate := mesh(chest, "ShoulderPlate", shape.mesh, Vector3(side * (0.34 + layer * 0.035), -layer * 0.075, 0), trim)
				plate.scale = shape.scale
				plate.rotation.z = side * -0.25
		# Faceted cloth folds with a split hem; independently editable mesh asset.
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var length := 0.6 if profile[2] == 0 else 1.15
		for x in range(10):
			for y in range(8):
				if x in [4,5] and y >= 6: continue
				for corner in [Vector2(0,0), Vector2(1,0), Vector2(0,1), Vector2(1,0), Vector2(1,1), Vector2(0,1)]:
					var u: float = (x + corner.x) / 10.0
					var v: float = (y + corner.y) / 8.0
					surface.set_uv(Vector2(u,v))
					surface.add_vertex(Vector3((u-0.5) * (0.72+v*0.2), -v*length, 0.24 + v*0.13 + sin(u*TAU*5)*0.035))
		surface.generate_normals()
		var cape_material := cloth.duplicate() as StandardMaterial3D
		cape_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh(chest,"SplitMantle",surface.commit(),Vector3.ZERO,cape_material)
		if profile[2] != 0:
			var head := Node3D.new()
			head.name = "Headwear"
			head.set_meta("bone", "Head")
			head.set_meta("mount_position", Vector3(0,2.35,0))
			root.add_child(head)
			var hat := CylinderMesh.new()
			hat.top_radius = 0.08 if profile[2] == 1 else 0.22
			hat.bottom_radius = 0.52 if profile[2] == 1 else 0.25
			hat.height = 0.2
			hat.radial_segments = 32
			mesh(head,"TravelHat" if profile[2] == 1 else "CeremonialCrown",hat,Vector3.ZERO,cloth if profile[2] == 1 else trim)
		own(root,root)
		var packed := PackedScene.new()
		assert(packed.pack(root) == OK)
		assert(ResourceSaver.save(packed,"res://assets/characters/clothing/bosses/"+style+".tscn") == OK)
		root.free()
	print("Saved twelve separate boss outfit scenes")
	quit()
