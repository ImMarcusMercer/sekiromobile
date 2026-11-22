extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("mist_materials")
	root.size = Vector2i(1200,800)
	var world := Node3D.new()
	root.add_child(world)
	var model := load("res://labs/boss_assets/mist_sentinel/mist_sentinel_low.glb").instantiate() as Node3D
	world.add_child(model)
	for frame in range(5): await process_frame
	var materials := []
	var seen_materials := {}
	var bounds := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var baked: ArrayMesh = mesh.bake_mesh_from_current_skeleton_pose() if mesh.skin != null else mesh.mesh
		for surface in range(baked.get_surface_count()):
			for point in baked.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var position: Vector3 = mesh.to_global(point)
				if first: bounds = AABB(position,Vector3.ZERO); first = false
				else: bounds = bounds.expand(position)
		for surface in range(mesh.mesh.get_surface_count()):
			var material: StandardMaterial3D = mesh.get_active_material(surface)
			assert(material != null)
			if seen_materials.has(material.get_instance_id()): continue
			seen_materials[material.get_instance_id()] = true
			var entry := {"name":material.resource_name,"albedo":material.albedo_texture.resource_path if material.albedo_texture else "MISSING", "normal":material.normal_texture.resource_path if material.normal_texture else "MISSING", "metallic":material.metallic_texture.resource_path if material.metallic_texture else "NONE", "roughness":material.roughness_texture.resource_path if material.roughness_texture else "NONE", "metallic_channel":material.metallic_texture_channel,"roughness_channel":material.roughness_texture_channel,"transparency":material.transparency,"albedo_factor":str(material.albedo_color),"roughness_factor":material.roughness,"metallic_factor":material.metallic}
			materials.append(entry)
	var fit := 2.4 / bounds.size.y
	model.scale *= fit
	model.position = Vector3(-bounds.get_center().x,-bounds.position.y,-bounds.get_center().z) * fit
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("4b5058")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = .55
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40,-30,0)
	world.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 40
	world.add_child(camera)
	var folder := "res://docs/boss_integration_v2/evidence/mist"
	DirAccess.make_dir_recursive_absolute(folder)
	for view in range(3):
		camera.position = [Vector3(0,1.5,5),Vector3(5,1.5,0),Vector3(0,1.5,-5)][view]
		camera.look_at(Vector3(0,1.2,0))
		for frame in range(8): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/source-import-"+str(view)+".png")
	var file := FileAccess.open("res://docs/boss_integration_v2/mist_materials.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),"materials":materials,"scope":"Actual GL Compatibility static material test; automatic specular/glossiness conversion is approximate. No combat or spectral effect acceptance."},"\t"))
	file.close()
	print("Mist static material inspection: ",materials.size()," imported materials; conversion warnings retained")
	world.queue_free()
	await process_frame
	quit()
