extends SceneTree

const OUTPUT := "res://assets/characters/clothing/shinobi/"

func _initialize() -> void:
	call_deferred("build")

func material(color: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.96
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var noise := FastNoiseLite.new()
	noise.frequency = 65.0
	var weave := NoiseTexture2D.new()
	weave.width = 128
	weave.height = 128
	weave.noise = noise
	weave.as_normal_map = true
	weave.bump_strength = 0.18
	mat.normal_enabled = true
	mat.normal_texture = weave
	mat.normal_scale = 0.24
	return mat

func region(point: Vector3) -> String:
	var x := absf(point.x)
	if point.y < 0.27: return "boots"
	if point.y < 0.94: return "trousers"
	if point.y < 1.02 and x < 0.25: return "sash"
	if point.y > 1.46 and point.y < 1.58 and x < 0.16: return "scarf"
	if point.y > 1.0 and point.y < 1.56 and x < 0.27: return "coat"
	if point.y > 1.32 and point.y < 1.60 and x >= 0.27 and x < 0.48: return "sleeves"
	if point.y > 1.32 and point.y < 1.60 and x >= 0.48 and x < 0.70: return "wraps"
	return ""

func seam(point: Vector3, part: String) -> Vector3:
	var planes: Array = []
	match part:
		"boots": planes = [[1, 0.27]]
		"trousers": planes = [[1, 0.27], [1, 0.94]]
		"coat": planes = [[1, 1.02], [1, 1.56], [0, -0.27], [0, 0.27]]
		"scarf": planes = [[1, 1.46], [1, 1.58], [0, -0.16], [0, 0.16]]
		"sash": planes = [[1, 0.94], [1, 1.02], [0, -0.25], [0, 0.25]]
		"sleeves": planes = [[0, signf(point.x) * 0.27], [0, signf(point.x) * 0.48], [1, 1.32], [1, 1.60]]
		"wraps": planes = [[0, signf(point.x) * 0.48], [0, signf(point.x) * 0.70], [1, 1.32], [1, 1.60]]
	var best := 100.0
	var selected := []
	for plane in planes:
		var distance := absf(point[int(plane[0])] - float(plane[1]))
		if distance < best:
			best = distance
			selected = plane
	if not selected.is_empty(): point[int(selected[0])] = float(selected[1])
	return point

func bind_index(skin: Skin, rig: Skeleton3D, label: String) -> int:
	for index in range(skin.get_bind_count()):
		if str(skin.get_bind_name(index)) == label: return index
		if skin.get_bind_name(index).is_empty() and skin.get_bind_bone(index) == rig.find_bone(label): return index
	assert(false, "Missing clothing bind: " + label)
	return 0

func tails(mesh: ArrayMesh, skin: Skin, rig: Skeleton3D, factor: float) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	for panel in [[-0.25, -0.055, 0.18], [0.055, 0.25, 0.18], [-0.25, -0.025, -0.18], [0.025, 0.25, -0.18]]:
		var start := vertices.size()
		for row in range(9):
			var down := float(row) / 8
			for column in range(13):
				var across := float(column) / 12
				var x := lerpf(panel[0], panel[1], across) * (1 + down * 0.17)
				var y := 0.97 - down * (0.47 + 0.025 * sin(across * PI) - absf(x) * 0.18)
				var z: float = panel[2] * (1 + down * 0.45) + sin(across * PI * 5) * 0.022 * down
				vertices.append(Vector3(x, y, z) * factor)
				normals.append(Vector3(0.05 * cos(across * PI * 3), 0.12, signf(panel[2])).normalized())
				uvs.append(Vector2(across, down))
				var thigh := "thigh_l" if x > 0 else "thigh_r"
				bones.append_array(PackedInt32Array([bind_index(skin, rig, "pelvis"), bind_index(skin, rig, thigh), 0, 0]))
				weights.append_array(PackedFloat32Array([1 - down * 0.45, down * 0.45, 0, 0]))
		for row in range(8):
			for column in range(12):
				var corner := start + row * 13 + column
				for index in [corner, corner + 1, corner + 14, corner, corner + 14, corner + 13]: indices.append(index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_name(mesh.get_surface_count() - 1, "SplitCoatTails")
	mesh.surface_set_material(mesh.get_surface_count() - 1, material("#955536"))

func build() -> void:
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for variant in ["male", "female"]:
		var source: Node3D = load("res://assets/characters/universal_base/base_" + variant + ".tscn").instantiate()
		root.add_child(source)
		var rig: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0]
		var body: MeshInstance3D
		for candidate in source.find_children("*", "MeshInstance3D", true, false):
			if str(candidate.name).to_lower().contains("superhero"): body = candidate
		assert(body != null)
		var factor := body.get_aabb().end.y / 1.82
		var output := ArrayMesh.new()
		var colors := {"coat": "#a9663e", "sleeves": "#935a3b", "trousers": "#293435", "sash": "#433c35", "scarf": "#8c8b7a", "wraps": "#a9a891", "boots": "#493d32"}
		for surface in range(body.mesh.get_surface_count()):
			var original := body.mesh.surface_get_arrays(surface)
			var positions: PackedVector3Array = original[Mesh.ARRAY_VERTEX]
			var source_indices: PackedInt32Array = original[Mesh.ARRAY_INDEX]
			for part in colors:
				var selected := PackedInt32Array()
				for face in range(0, source_indices.size(), 3):
					var center := (positions[source_indices[face]] + positions[source_indices[face + 1]] + positions[source_indices[face + 2]]) / (3 * factor)
					if region(center) == part:
						selected.append_array(source_indices.slice(face, face + 3))
				if part in ["coat", "sleeves"]:
					tailored(output, body, original, part, factor, colors[part])
					continue
				if selected.is_empty(): continue
				# Weld position keys across UV seams, then straighten real garment hems.
				var edges := {}
				for face in range(0, selected.size(), 3):
					for side in range(3):
						var a := positions[selected[face + side]].snapped(Vector3.ONE * 0.0001)
						var b := positions[selected[face + (side + 1) % 3]].snapped(Vector3.ONE * 0.0001)
						var key := "%s|%s" % [a, b] if str(a) < str(b) else "%s|%s" % [b, a]
						if not edges.has(key): edges[key] = {"count": 0, "a": a, "b": b}
						edges[key].count += 1
				var boundary := {}
				for edge in edges.values():
					if edge.count == 1:
						boundary[edge.a] = true
						boundary[edge.b] = true
				var remap := {}
				var used := PackedInt32Array()
				var indices := PackedInt32Array()
				for old in selected:
					if not remap.has(old):
						remap[old] = used.size()
						used.append(old)
					indices.append(remap[old])
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				for attribute in range(Mesh.ARRAY_INDEX):
					if attribute >= Mesh.ARRAY_CUSTOM0 and attribute <= Mesh.ARRAY_CUSTOM3: continue
					if original[attribute] == null or original[attribute].is_empty(): continue
					var stride := int(original[attribute].size() / positions.size())
					var copied: Variant = original[attribute].duplicate()
					copied.resize(used.size() * stride)
					for vertex in range(used.size()):
						for component in range(stride): copied[vertex * stride + component] = original[attribute][used[vertex] * stride + component]
					arrays[attribute] = copied
				var garment_positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var garment_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for vertex in range(garment_positions.size()):
					garment_positions[vertex] += garment_normals[vertex] * (0.025 if part in ["coat", "trousers", "sleeves"] else 0.018) * factor
					if boundary.has(positions[used[vertex]].snapped(Vector3.ONE * 0.0001)):
						garment_positions[vertex] = seam(garment_positions[vertex] / factor, part) * factor
					var point := garment_positions[vertex] / factor
					if part in ["coat", "sleeves", "trousers"]:
						var fold := sin(point.y * 58.0 + absf(point.x) * 17.0) * 0.004
						garment_positions[vertex] += garment_normals[vertex] * fold * factor
					if part == "coat": garment_positions[vertex].z *= 1.12
					if part == "trousers":
						garment_positions[vertex].x += signf(point.x) * sin(clampf((point.y - 0.27) / 0.67, 0, 1) * PI) * 0.018 * factor
				arrays[Mesh.ARRAY_VERTEX] = garment_positions
				arrays[Mesh.ARRAY_INDEX] = indices
				var flags: int = body.mesh.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
				output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
				output.surface_set_name(output.get_surface_count() - 1, part.capitalize())
				output.surface_set_material(output.get_surface_count() - 1, material(colors[part]))
		tails(output, body.skin, rig, factor)
		var underrobe := ArrayMesh.new()
		var original := body.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = original[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = original[Mesh.ARRAY_NORMAL]
		var selected := PackedInt32Array()
		var source_indices: PackedInt32Array = original[Mesh.ARRAY_INDEX]
		for face in range(0,source_indices.size(),3):
			var center := (points[source_indices[face]]+points[source_indices[face+1]]+points[source_indices[face+2]])/(3*factor)
			if center.y>0.98 and center.y<1.565 and absf(center.x)<0.50: selected.append_array(source_indices.slice(face,face+3))
		for vertex in range(points.size()): points[vertex] += normals[vertex]*0.008*factor
		original[Mesh.ARRAY_VERTEX] = points
		original[Mesh.ARRAY_INDEX] = selected
		for attribute in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1): original[attribute] = null
		underrobe.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,original,[],{},body.mesh.surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		underrobe.surface_set_material(0,material("#514c40"))
		assert(ResourceSaver.save(underrobe,OUTPUT+variant+"_underrobe.res")==OK)
		assert(ResourceSaver.save(output, OUTPUT + variant + "_outfit.res") == OK)
		assert(ResourceSaver.save(body.skin.duplicate(), OUTPUT + variant + "_skin.tres") == OK)
		print("Built independent ", variant, " shinobi outfit: ", output.get_surface_count(), " garment surfaces")
		source.queue_free()
		await process_frame
	quit()


func tailored(output: ArrayMesh, body: MeshInstance3D, original: Array, part: String, factor: float, tint: String) -> void:
	var positions := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	var points: PackedVector3Array = original[Mesh.ARRAY_VERTEX]
	var original_bones: PackedInt32Array = original[Mesh.ARRAY_BONES]
	var original_weights: PackedFloat32Array = original[Mesh.ARRAY_WEIGHTS]
	var influences := int(original_weights.size()/points.size())
	var rings := [[1.00,0.215,0.152],[1.08,0.215,0.153],[1.18,0.225,0.16],[1.30,0.26,0.17],[1.40,0.275,0.164],[1.46,0.28,0.16],[1.50,0.235,0.135],[1.535,0.105,0.082]]
	var sides := [0.0] if part == "coat" else [-1.0,1.0]
	for side in sides:
		var start := positions.size()
		for row in range(8):
			for segment in range(33):
				var a := float(segment)/32*TAU
				var point: Vector3
				if part == "coat":
					var ring: Array = rings[row]
					var fold := sin(a*9.0+row*0.55)*0.004
					point = Vector3(sin(a)*(ring[1]+fold),ring[0],cos(a)*(ring[2]+fold)-0.025)
				else:
					var t := float(row)/7
					var radius := lerpf(0.137,0.084,t)+sin(t*PI*5)*0.004
					point = Vector3(side*lerpf(0.205,0.493,t),1.455+sin(a)*radius,-0.06+cos(a)*radius)
				point *= factor
				positions.append(point)
				uv.append(Vector2(float(segment)/32,float(row)/7))
				# Blend four nearby source weights instead of copying one vertex.
				# This prevents abrupt shoulder/elbow seams on the tailored shell.
				var nearest: Array = []
				for index in range(points.size()):
					var d := points[index].distance_squared_to(point)
					if nearest.size() < 4 or d < float(nearest[-1][0]):
						nearest.append([d, index])
						nearest.sort_custom(func(a,b): return a[0] < b[0])
						if nearest.size() > 4: nearest.pop_back()
				var combined := {}
				for neighbor in nearest:
					var share := 1.0 / maxf(float(neighbor[0]), 0.00001)
					for influence in range(influences):
						var index: int = int(neighbor[1]) * influences + influence
						var bone: int = original_bones[index]
						combined[bone] = float(combined.get(bone, 0.0)) + original_weights[index] * share
				var weighted := []
				for bone in combined: weighted.append([combined[bone], bone])
				while weighted.size() < 4: weighted.append([0.0, 0])
				weighted.sort_custom(func(a,b):return a[0]>b[0])
				var total := 0.0
				for i in range(4): total += weighted[i][0]
				for i in range(4):
					bones.append(weighted[i][1])
					weights.append(weighted[i][0]/maxf(total,0.001))
		for row in range(7):
			for segment in range(32):
				var v := start+row*33+segment
				indices.append_array(PackedInt32Array([v,v+1,v+34,v,v+34,v+33]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var temp := ArrayMesh.new()
	temp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var smooth := SurfaceTool.new()
	smooth.create_from(temp,0)
	smooth.generate_normals()
	var result := smooth.commit()
	output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,result.surface_get_arrays(0))
	output.surface_set_name(output.get_surface_count()-1,part.capitalize())
	output.surface_set_material(output.get_surface_count()-1,material(tint))
