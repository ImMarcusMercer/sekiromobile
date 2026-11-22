extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	root.size = Vector2i(1200, 700)
	var world := Node3D.new()
	root.add_child(world)
	var supplied := load("res://samurai.glb").instantiate() as Node3D
	world.add_child(supplied)
	var sword: MeshInstance3D
	for mesh in supplied.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == "pCylinder21_2_initialShadingGroup_0": sword = mesh
	assert(sword != null)
	var display := MeshInstance3D.new()
	display.mesh = sword.mesh
	display.scale = Vector3.ONE * .01
	display.position = Vector3(-.295, 0, 0)
	world.add_child(display)
	supplied.queue_free()
	var environment := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#555b67")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color.WHITE
	sky.ambient_light_energy = .7
	environment.environment = sky
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	world.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.3
	world.add_child(camera)
	camera.position = Vector3(0, .7, 1)
	camera.look_at(Vector3.ZERO)
	for frame in range(20): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/visual_rebuild/evidence/samurai-source-weapon.png")
	world.queue_free()
	await process_frame
	quit()
