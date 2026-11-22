extends SceneTree
func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	call_deferred("check")
func check() -> void:
	var world := Node3D.new()
	root.add_child(world)
	for style in ["hound", "rooster", "dragon"]:
		var actor := Fighter.new()
		world.add_child(actor)
		actor.set_physics_process(false)
		actor.ai_style = style
		EnemyAppearance.configure(actor, style)
		actor.velocity = Vector3(0,0,-4)
		await process_frame
		if style != "dragon":
			var body := actor.visual.get_node("Creature")
			var legs := body.find_children("Leg*", "MeshInstance3D", false, false)
			assert(legs.size() == (4 if style == "hound" else 2))
			if style == "rooster": assert(body.find_children("Wing*", "MeshInstance3D", false, false).size() == 2)
			var old := []
			for leg in legs: old.append(leg.transform)
			for frame in range(10): await process_frame
			for index in range(legs.size()):
				assert(legs[index].transform.is_finite())
				assert(not legs[index].transform.is_equal_approx(old[index]), "Every leg must animate")
		else:
			var dragon := actor.visual.get_node("SkyDragon")
			assert(dragon.find_children("Foreleg*", "MeshInstance3D", false, false).size() == 4)
			assert(dragon.body_material != null)
		actor.queue_free()
		await process_frame
	world.queue_free()
	await process_frame
	await process_frame
	print("PASS creature motion: four hound legs, two rooster legs/wings, four dragon legs and tail material")
	quit()
