extends SceneTree
func _initialize() -> void: call_deferred("review")
func review() -> void:
	root.size = Vector2i(960,720)
	var world := Node3D.new()
	root.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35,-30,0)
	world.add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("343d49")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = .6
	world.add_child(environment)
	var camera := Camera3D.new()
	camera.fov = 40
	camera.position = Vector3(0,1.5,-6)
	world.add_child(camera)
	camera.look_at(Vector3(0,1.2,0))
	for role in ["illusion","colossus","father","wolf_two"]:
		var model := load("res://assets/characters/boss_models/"+role+"/model.glb").instantiate() as Node3D
		world.add_child(model)
		for frame in range(10): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/boss_integration_runtime/evidence/"+role+"-rest.png")
		model.queue_free()
		await process_frame
	world.queue_free()
	await process_frame
	quit()
