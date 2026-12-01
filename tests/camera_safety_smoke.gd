extends SceneTree

func _initialize() -> void:
	create_timer(10).timeout.connect(func(): quit(1))
	run.call_deferred()

func wall(x: float, safety: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("fall_protection", safety)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.5, 8, 8)
	collider.shape = box
	body.add_child(collider)
	body.position.x = x
	root.add_child(body)
	return body

func run() -> void:
	var first := wall(2, true)
	wall(4, true)
	var visible := wall(6, false)
	await physics_frame
	await physics_frame
	var space := root.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3(5, 0, 0), 1)
	assert(space.intersect_ray(ray).collider == first, "Safety still blocks ordinary physics queries")
	assert(CombatCamera.obstruction(space, ray).is_empty(), "Camera passes multiple invisible walls")
	ray = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3(8, 0, 0), 1)
	assert(CombatCamera.obstruction(space, ray).collider == visible, "Real scenery behind safety still blocks camera")
	var actor := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	actor.add_child(shape)
	root.add_child(actor)
	await physics_frame
	assert(actor.move_and_collide(Vector3(5, 0, 0)) != null)
	assert(actor.position.x < 2, "Safety remains solid to characters")
	print("PASS camera ignores invisible safety walls, preserves scenery obstruction and character collision")
	quit()
