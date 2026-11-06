extends MeshInstance3D

func _ready() -> void:
	var lacquer := StandardMaterial3D.new()
	lacquer.albedo_color = Color("#19262b")
	lacquer.metallic = 0.25
	lacquer.roughness = 0.24
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#b7995c")
	metal.metallic = 0.72
	metal.roughness = 0.29
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color("#675e4d")
	cord.roughness = 0.92
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(40):
		for segment in range(32):
			for corner in [[row,segment],[row+1,segment],[row+1,segment+1],[row,segment],[row+1,segment+1],[row,segment+1]]:
				var t := float(corner[0])/40
				var a := float(corner[1])/32 * TAU
				var taper := lerpf(0.38,1.0,smoothstep(0,0.18,t))
				surface.set_uv(Vector2(float(corner[1])/32,t))
				surface.add_vertex(Vector3(sin(a)*0.052*taper + 0.095*pow(1-t,2), lerpf(-0.68,0.68,t), cos(a)*0.031*taper))
	surface.generate_normals()
	mesh = surface.commit()
	material_override = lacquer
	for y in [-0.64,-0.55,0.36,0.61,0.68]:
		var fitting := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.046
		ring.outer_radius = 0.059
		ring.rings = 32
		ring.ring_segments = 12
		fitting.mesh = ring
		fitting.scale = Vector3(1,0.48,0.64)
		fitting.position = Vector3(0.095*pow(1-(y+0.68)/1.36,2),y,0)
		fitting.material_override = metal
		add_child(fitting)
	# Raised diagonal sageo wrapping follows the lacquered sheath.
	var wraps := SurfaceTool.new()
	wraps.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(160):
		for corner in [[i,-1.0],[i+1,-1.0],[i+1,1.0],[i,-1.0],[i+1,1.0],[i,1.0]]:
			var t := float(corner[0])/160
			var angle := t*TAU*9
			wraps.add_vertex(Vector3(sin(angle)*0.057+0.005,lerpf(0.16,0.50,t)+corner[1]*0.008,cos(angle)*0.036))
	wraps.generate_normals()
	var wrapping := MeshInstance3D.new()
	wrapping.name = "WovenSageo"
	wrapping.mesh = wraps.commit()
	wrapping.material_override = cord
	add_child(wrapping)
