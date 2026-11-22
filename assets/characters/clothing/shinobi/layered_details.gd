extends Node3D

const SHOULDER_ARMOR_PATH := "res://assets/characters/equipment/iron_reed/shoulder_armor.glb"

var hanging: Array[Node3D] = []
var fighter: Fighter
var phase := 0.0
var cloth: StandardMaterial3D
var leather: StandardMaterial3D
var linen: StandardMaterial3D

func fabric(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.96
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var noise := FastNoiseLite.new()
	noise.frequency = 75.0
	var weave := NoiseTexture2D.new()
	weave.width = 128
	weave.height = 128
	weave.noise = noise
	weave.as_normal_map = true
	weave.bump_strength = 0.22
	mat.normal_enabled = true
	mat.normal_texture = weave
	mat.normal_scale = 0.32
	return mat

func setup(visual: BaseCharacterVisual, actor: Fighter) -> void:
	fighter = actor
	cloth = fabric(Color("#563c2b") if actor.is_player else Color("#333c43"))
	if actor.get_meta("preview_iron_reed_coat", false): cloth.albedo_color = Color("#34434b")
	leather = fabric(Color("#39332b"))
	linen = fabric(Color("#aca38c"))
	var rig := visual.skeleton
	var factor := rig.get_bone_global_rest(rig.find_bone("Head")).origin.y / 1.5998
	# Separate overlapping lapels and under-robe; fitted in the supplied rig's
	# rest coordinates, then attached to the appropriate body bone.
	for side in [-1.0,1.0]:
		if not actor.get_meta("preview_iron_reed_coat", false):
			strip(visual,"spine_03",[Vector3(side*0.13,1.51,0.105),Vector3(side*0.10,1.39,0.16),Vector3(-side*0.045,1.18,0.17),Vector3(-side*0.075,1.02,0.15)],0.045,linen,factor)
			strip(visual,"spine_03",[Vector3(side*0.16,1.50,0.11),Vector3(side*0.13,1.37,0.17),Vector3(side*0.02,1.18,0.18),Vector3(-side*0.04,1.02,0.16)],0.021,cloth,factor)
		# Ribbed bracers and greaves add visible wrapped layers, not body paint.
		for index in range(7):
			var arm_x: float = side*(0.51+index*0.024)
			band(visual,"lowerarm_l" if side>0 else "lowerarm_r",Vector3(arm_x,1.455,-0.065),Vector3(0,0,PI/2),Vector3(0.048,0.011,0.043),linen,factor)
		if not actor.get_meta("preview_iron_reed_coat", false):
			for index in range(6):
				band(visual,"calf_l" if side>0 else "calf_r",Vector3(side*0.114,0.20+index*0.038,-0.045),Vector3.ZERO,Vector3(0.073,0.012,0.065),linen,factor)
		# Layered shoulder reinforcement and belt pouches.
		if actor.get_meta("preview_iron_reed_armor", false):
			var arm := "upperarm_l" if side > 0 else "upperarm_r"
			var armor_socket := visual.socket("IronReedShoulder", arm)
			var armor := load(SHOULDER_ARMOR_PATH).instantiate() as Node3D
			armor_socket.add_child(armor)
			# Candidate only: guard pose fit has not passed visual QA.
			var fitted := Transform3D(Basis.from_scale(Vector3(side, 1, 1) * factor), Vector3.ZERO)
			armor.transform = rig.get_bone_global_rest(rig.find_bone(arm)).affine_inverse() * fitted
		else:
			for index in range(3):
				var plate := BoxMesh.new()
				plate.size = Vector3(0.075,0.018,0.14)*factor
				attach(visual,"upperarm_l" if side>0 else "upperarm_r",plate,Vector3(side*(0.235+index*0.043),1.51-index*0.014,-0.04)*factor,leather)
		var pouch := CapsuleMesh.new()
		pouch.radius = 0.047*factor
		pouch.height = 0.13*factor
		pouch.radial_segments = 20
		pouch.rings = 8
		attach(visual,"pelvis",pouch,Vector3(side*0.23,0.94,-0.07)*factor,leather)
	# Braided waist cord and individual hanging sash ends.
	for index in range(3): band(visual,"pelvis",Vector3(0,0.98+index*0.018,-0.02),Vector3.ZERO,Vector3(0.255,0.012,0.183),cloth,factor)
	for side in [-1.0,1.0]:
		var sash := strip(visual,"pelvis",[Vector3(side*0.06,0.97,0.19),Vector3(side*0.09,0.85,0.21),Vector3(side*0.1,0.69,0.24),Vector3(side*0.14,0.56,0.25)],0.032,cloth,factor)
		sash.set_meta("rest_transform",sash.transform)
		hanging.append(sash)

func attach(visual: BaseCharacterVisual, bone: String, geometry: Mesh, center: Vector3, mat: Material) -> MeshInstance3D:
	var socket := visual.socket("Outfit"+bone,bone)
	var part := MeshInstance3D.new()
	part.mesh = geometry
	part.material_override = mat
	socket.add_child(part)
	part.transform = visual.skeleton.get_bone_global_rest(visual.skeleton.find_bone(bone)).affine_inverse()*Transform3D(Basis.IDENTITY,center)
	return part

func band(visual: BaseCharacterVisual,bone: String,center: Vector3,rotation_: Vector3,radius: Vector3,mat: Material,factor: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 8
	var part := attach(visual,bone,torus,center*factor,mat)
	part.transform = visual.skeleton.get_bone_global_rest(visual.skeleton.find_bone(bone)).affine_inverse()*Transform3D(Basis.from_euler(rotation_).scaled(Vector3(radius.x,radius.y*7.0,radius.z)*factor),center*factor)

func strip(visual: BaseCharacterVisual,bone: String,points: Array,width: float,mat: Material,factor: float) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(points.size()-1):
		for corner in [[row,-1.0],[row,1.0],[row+1,1.0],[row,-1.0],[row+1,1.0],[row+1,-1.0]]:
			var point: Vector3 = points[corner[0]]
			point.x += corner[1]*width
			surface.set_uv(Vector2((corner[1]+1)*0.5,float(corner[0])/(points.size()-1)))
			surface.add_vertex(point*factor)
	surface.generate_normals()
	return attach(visual,bone,surface.commit(),Vector3.ZERO,mat)

func _process(delta: float) -> void:
	if not is_instance_valid(fighter): return
	phase += delta*5.0
	var speed := Vector2(fighter.velocity.x,fighter.velocity.z).length()
	for index in range(hanging.size()):
		# A tiny rest-space twist gives the hanging cloth secondary motion,
		# while attachment follows the pelvis through every combat pose.
		var part := hanging[index]
		var amount := sin(phase+index*1.5)*(0.006+minf(speed,12)*0.002)
		var resting: Transform3D = part.get_meta("rest_transform")
		part.transform = resting * Transform3D(Basis(Vector3.RIGHT,amount),Vector3.ZERO)
