class_name DragonVisual
extends Node3D

var actor: Fighter
var head: Node3D
var jaw: Node3D
var clock := 0.0
var limb_rest := {}
var body_material: ShaderMaterial

func material(color: String, metallic := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color(color)
	result.metallic = metallic
	result.roughness = 0.48
	return result

func ellipsoid(parent: Node3D, name_: String, point: Vector3, dimensions: Vector3, skin: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name_
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1
	mesh.radial_segments = 24
	mesh.rings = 12
	node.mesh = mesh
	node.scale = dimensions
	node.position = point
	node.material_override = skin
	parent.add_child(node, true)
	return node

func _ready() -> void:
	var skin := material("#487d78", 0.25)
	var belly := material("#b8bd9a")
	var ivory := material("#e4d5a9")
	var eye := material("#edcf56")
	eye.emission_enabled = true
	eye.emission = Color("#a9861d")
	var body := MeshInstance3D.new()
	body.mesh = body_mesh()
	body_material = ShaderMaterial.new()
	body_material.shader = preload("res://assets/characters/animations/dragon_motion.gdshader")
	body.material_override = body_material
	add_child(body)
	# Dorsal scales run along the continuous tapered body.
	for i in range(20):
		var t := float(i) / 19
		var point := Vector3(sin(t * TAU) * 0.48, 1.3 - t * 0.65, 0.1 + t * 2.2)
		var radius := lerpf(0.74, 0.08, t)
		if i < 15:
			var spine := CylinderMesh.new()
			spine.top_radius = 0
			spine.bottom_radius = radius * 0.2
			spine.height = 0.25 + radius * 0.2
			spine.radial_segments = 12
			var ridge := MeshInstance3D.new()
			ridge.mesh = spine
			ridge.material_override = ivory
			ridge.position = point + Vector3.UP * radius * 0.55
			add_child(ridge)
	for side in [-1.0, 1.0]:
		for z in [0.25, 1.15]:
			ellipsoid(self, "Haunch", Vector3(side * 0.43,0.75,z),Vector3(0.4,0.55,0.48),skin)
			ellipsoid(self, "Foreleg",Vector3(side * 0.58,0.4,z-0.15),Vector3(0.18,0.7,0.23),skin)
			for toe in range(3): ellipsoid(self,"Claw",Vector3(side*0.58+(toe-1)*0.095,0.12,z-0.37),Vector3(0.075,0.1,0.3),ivory)
	head = Node3D.new()
	head.name = "DragonHead"
	head.position = Vector3(0,1.7,-0.4)
	add_child(head)
	ellipsoid(head,"Skull",Vector3.ZERO,Vector3(0.8,0.65,0.95),skin)
	ellipsoid(head,"Snout",Vector3(0,-0.06,-0.48),Vector3(0.55,0.32,0.75),skin)
	jaw = Node3D.new()
	jaw.position = Vector3(0,-0.19,-0.16)
	head.add_child(jaw)
	ellipsoid(jaw,"LowerJaw",Vector3(0,0,-0.32),Vector3(0.48,0.15,0.68),belly)
	for side in [-1.0,1.0]:
		ellipsoid(head,"Eye",Vector3(side*0.33,0.10,-0.31),Vector3(0.09,0.065,0.10),eye)
		ellipsoid(head,"Brow",Vector3(side*0.31,0.19,-0.29),Vector3(0.23,0.12,0.35),skin)
		ellipsoid(head,"Nostril",Vector3(side*0.15,0.01,-0.8),Vector3(0.07,0.04,0.06),material("#172e2c"))
		for i in range(1):
			var horn := CylinderMesh.new()
			horn.top_radius = 0.02
			horn.bottom_radius = 0.1-i*0.02
			horn.height = 0.72
			horn.radial_segments = 12
			var node := MeshInstance3D.new()
			node.mesh = horn
			node.material_override = ivory
			node.position = Vector3(side*(0.25+i*0.04),0.55+i*0.17,0.15+i*0.1)
			node.rotation.x = 0.45
			head.add_child(node)

func _process(delta: float) -> void:
	if not is_instance_valid(actor): return
	clock += delta
	var strike := actor.attack_left > 0
	var target := Vector3(0,1.7,-0.4)
	if strike: target += Vector3(0,-0.2,-0.5)
	if actor.stagger_left > 0: target.y = 0.8
	head.position = head.position.lerp(target + Vector3(0,sin(clock*1.8)*0.035,0),1-exp(-10*delta))
	var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	body_material.set_shader_parameter("phase", clock * 1.4)
	body_material.set_shader_parameter("amplitude", 0.025 + minf(speed * 0.01, 0.04))
	for part in get_children():
		if not part is MeshInstance3D: continue
		if not limb_rest.has(part): limb_rest[part] = part.transform
		var rest: Transform3D = limb_rest[part]
		var pose := rest
		if str(part.name).begins_with("Foreleg") or str(part.name).begins_with("Haunch") or str(part.name).begins_with("Claw"):
			var phase := clock * (2.0 + speed) + rest.origin.z * 3.0 + (PI if rest.origin.x > 0 else 0.0)
			pose.origin.y += maxf(0, sin(phase)) * minf(speed * 0.025, 0.10)
			pose.origin.z += sin(phase) * minf(speed * 0.02, 0.08)
		else:
			var tail_weight := clampf((rest.origin.z - 0.1) / 2.2, 0, 1)
			pose.origin.x += sin(clock * 1.4 + tail_weight * 3.0) * tail_weight * tail_weight * (0.025 + minf(speed * 0.01, 0.04))
		part.transform = part.transform.interpolate_with(pose, 1.0 - exp(-10.0 * delta))
	jaw.rotation.x = lerpf(jaw.rotation.x, 0.5 if strike else 0.04, 1-exp(-14*delta))

func body_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(36):
		for ring in range(20):
			for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
				var t: float = (i + corner.x) / 36.0
				var angle: float = (ring + corner.y) / 20.0 * TAU
				var center := Vector3(sin(t*TAU)*0.48,1.3-t*0.65,0.1+t*2.2)
				var radius := lerpf(0.37,0.025,t)
				surface.set_uv(Vector2(angle / TAU,t))
				surface.add_vertex(center + Vector3(cos(angle)*radius,sin(angle)*radius,0))
	surface.generate_normals()
	return surface.commit()
