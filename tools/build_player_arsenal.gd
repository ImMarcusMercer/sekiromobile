extends SceneTree

const OUT := "res://assets/weapons/player/"
var steel: StandardMaterial3D
var brass: StandardMaterial3D
var wood: StandardMaterial3D
var red: StandardMaterial3D

func material(color: String, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

func mesh(parent: Node3D, name_: String, shape: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name_
	node.mesh = shape
	node.position = at
	node.material_override = mat
	parent.add_child(node)
	return node

func rod(parent: Node3D, name_: String, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = a.distance_to(b)
	cylinder.radial_segments = 16
	var node := mesh(parent,name_,cylinder,(a+b)*.5,mat)
	node.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return node

func own(node: Node, root_: Node) -> void:
	for child in node.get_children():
		child.owner = root_
		own(child,root_)

func save_model(node: Node3D, filename: String) -> void:
	root.add_child(node)
	own(node,node)
	var packed := PackedScene.new()
	assert(packed.pack(node) == OK)
	assert(ResourceSaver.save(packed,OUT+filename+".tscn") == OK)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	assert(doc.append_from_scene(node,state) == OK)
	assert(doc.write_to_filesystem(state,"res://art_sources/player_arsenal/"+filename+".glb") == OK)
	node.queue_free()

func _initialize() -> void:
	call_deferred("build")

func build() -> void:
	DirAccess.make_dir_recursive_absolute("res://art_sources/player_arsenal/")
	FileAccess.open("res://art_sources/player_arsenal/.gdignore",FileAccess.WRITE).close()
	DirAccess.make_dir_recursive_absolute(OUT)
	steel = material("#7e8891",.85,.28)
	brass = material("#a5834e",.78,.34)
	wood = material("#392b24",.0,.74)
	red = material("#74232b",.20,.55)
	# Original blade: curved, bevelled diamond section, no imported reference geometry.
	var sword := Node3D.new()
	sword.name = "AshenOathBlade"
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(48):
		for side in range(4):
			for corner in [[row,side],[row+1,side],[row+1,side+1],[row,side],[row+1,side+1],[row,side+1]]:
				var t := float(corner[0])/48
				var angle := float(corner[1])/4*TAU
				var width := .038*(1.0-smoothstep(.82,1.0,t))+.001
				surface.set_uv(Vector2(float(corner[1])/4,t))
				surface.add_vertex(Vector3(sin(angle)*width-.09*t*t,1.28*t,cos(angle)*.009))
	surface.generate_normals()
	mesh(sword,"ForgedCrimsonBlade",surface.commit(),Vector3.ZERO,material("#982e39",.82,.25))
	rod(sword,"WrappedHilt",Vector3(0,-.35,0),Vector3(0,-.02,0),.028,wood)
	for i in range(15):
		var y := -.325+i*.020
		rod(sword,"CrossBindingA%d"%i,Vector3(-.024,y,.019),Vector3(.024,y+.026,.019),.006,red)
		rod(sword,"CrossBindingB%d"%i,Vector3(.024,y,-.019),Vector3(-.024,y+.026,-.019),.006,red)
	var guard := CylinderMesh.new()
	guard.top_radius = .083; guard.bottom_radius = .083; guard.height = .014; guard.radial_segments = 12
	var node := mesh(sword,"OctagonalTsuba",guard,Vector3(0,-.008,0),brass)
	node.scale.z = .68
	rod(sword,"Pommel",Vector3(0,-.36,0),Vector3(0,-.335,0),.031,brass)
	rod(sword,"BladeCollar",Vector3.ZERO,Vector3(0,.055,0),.039,brass).scale.z = .42
	save_model(sword,"ashen_oath_blade")
	# A genuinely open, thin-walled saya with an inner surface and lip.
	var saya := Node3D.new()
	saya.name = "EmptyLeftHipSaya"
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	for inner in [false,true]:
		for row in range(32):
			for segment in range(24):
				var corners := [[row,segment],[row+1,segment],[row+1,segment+1],[row,segment],[row+1,segment+1],[row,segment+1]]
				if inner: corners.reverse()
				for corner in corners:
					var t := float(corner[0])/32
					var angle := float(corner[1])/24*TAU
					var radius := (.046 if inner else .057)*lerpf(1,.50,t)
					shell.add_vertex(Vector3(sin(angle)*radius-.06*t*t,-1.28*t,cos(angle)*radius*.58))
	shell.generate_normals()
	mesh(saya,"HollowLacquerShell",shell.commit(),Vector3.ZERO,material("#182029",.22,.30))
	for y in [0.0,-.10,-.46,-1.25]:
		var ring := TorusMesh.new()
		ring.inner_radius = .042 if y > -1 else .019
		ring.outer_radius = .063 if y > -1 else .033
		ring.rings = 24; ring.ring_segments = 8
		mesh(saya,"SayaFitting",ring,Vector3(-.06*pow(y/1.28,2),y,0),brass).scale = Vector3(1,.45,.58)
	save_model(saya,"empty_hip_scabbard")
	var spear := Node3D.new()
	spear.name = "ReedYari"
	rod(spear,"HardwoodShaft",Vector3(-.80,0,0),Vector3(1.96,0,0),.032,wood)
	rod(spear,"Socket",Vector3(1.80,0,0),Vector3(2.02,0,0),.042,brass)
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := [Vector3(1.95,0,0),Vector3(2.14,.105,0),Vector3(2.49,0,0),Vector3(2.14,-.105,0),Vector3(2.14,0,.025),Vector3(2.14,0,-.025)]
	for face in [[0,1,4],[1,2,4],[2,3,4],[3,0,4],[1,0,5],[2,1,5],[3,2,5],[0,3,5]]:
		for index in face: leaf.add_vertex(points[index])
	leaf.generate_normals()
	mesh(spear,"ForgedLeafBlade",leaf.commit(),Vector3.ZERO,steel)
	for i in range(12): rod(spear,"GripBinding",Vector3(-.05+i*.035,0,0),Vector3(-.03+i*.035,0,0),.036,red)
	rod(spear,"ButtCap",Vector3(-.84,0,0),Vector3(-.73,0,0),.038,brass)
	save_model(spear,"reed_yari")
	var hammer := Node3D.new()
	hammer.name = "IronMountainHammer"
	rod(hammer,"HardwoodHaft",Vector3(-.28,0,0),Vector3(1.44,0,0),.045,wood)
	var head := CylinderMesh.new()
	head.top_radius = .27; head.bottom_radius = .27; head.height = .68; head.radial_segments = 8
	mesh(hammer,"OctagonalIronHead",head,Vector3(1.45,0,0),steel)
	for y in [-.33,.33]:
		var cap := CylinderMesh.new()
		cap.top_radius = .29; cap.bottom_radius = .29; cap.height = .045; cap.radial_segments = 8
		mesh(hammer,"BrassStrikingRim",cap,Vector3(1.45,y,0),brass)
	for i in range(12): rod(hammer,"HaftBinding",Vector3(-.20+i*.035,0,0),Vector3(-.18+i*.035,0,0),.049,red)
	save_model(hammer,"iron_mountain_hammer")
	print("BUILT original player blade, hollow hip saya, spear and hammer; editable TSCN + GLB")
	quit()
