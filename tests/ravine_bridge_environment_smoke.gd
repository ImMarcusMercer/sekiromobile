extends SceneTree

const OUT := "res://docs/ravine_bridge_evidence/"

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	check.call_deferred()

func collision_contract(arena: ArenaBuilder) -> Array:
	var result := []
	for body in arena.find_children("*","StaticBody3D",true,false):
		for child in body.get_children():
			if child is CollisionShape3D:
				result.append({"position":str(body.position),"rotation":str(body.rotation),"size":str((child.shape as BoxShape3D).size),"shape_position":str(child.position),"layer":body.collision_layer,"mask":body.collision_mask})
	result.sort_custom(func(a,b): return JSON.stringify(a)<JSON.stringify(b))
	return result

func visible_geometry(root_: Node) -> Dictionary:
	var triangles := 0; var meshes := 0
	for node in root_.find_children("*","MeshInstance3D",true,false):
		if not node.is_visible_in_tree(): continue
		meshes += 1
		triangles += node.mesh.get_faces().size()/3
	return {"visible_meshes":meshes,"triangles":triangles}

func check() -> void:
	# Historical V1 bridge regression. The current full-roster layer has its own suite.
	ArenaBuilder.use_map_upgrade = false
	ArenaBuilder.use_edge_safety = false
	preload("res://tests/oath_test_fixture.gd").isolate("ravine_environment")
	root.get_node("CombatSound").effects_enabled = false
	var fingerprint := NetworkManager.fingerprint()
	var profile := JSON.stringify(PlayerProgress.current().data)
	var baseline := {}; var reports := {}; var legacy_other := {}
	ArenaBuilder.use_ravine_upgrade = false
	for index in range(5):
		var arena := ArenaBuilder.new(); root.add_child(arena); arena.build(index); arena.decorate_chapter(7)
		if index == 3: baseline = {"collision":collision_contract(arena),"geometry":visible_geometry(arena)}
		else: legacy_other[index] = {"collision":collision_contract(arena),"geometry":visible_geometry(arena)}
		arena.queue_free(); await physics_frame; await process_frame
	ArenaBuilder.use_ravine_upgrade = true
	for index in range(5):
		var arena := ArenaBuilder.new(); root.add_child(arena); arena.build(index); arena.decorate_chapter(7)
		await physics_frame; await process_frame
		if index != 3:
			assert(legacy_other[index] == {"collision":collision_contract(arena),"geometry":visible_geometry(arena)},"Other arena changed: "+str(index))
		else:
			assert(collision_contract(arena)==baseline.collision,"Decorative kit must not change collision contract")
			assert(collision_contract(arena).size()==5)
			assert(arena.find_children("*","NavigationRegion3D",true,false).is_empty(),"Existing bridge uses collision steering, not a new navmesh")
			for x in [-4.5,0,4.5]:
				for z in [-13,-7,0,7,13]:
					var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,2,z),Vector3(x,-1,z),1))
					assert(not hit.is_empty() and absf(hit.position.y)<.001,"Deck collision must remain at y=0")
			for target in [Vector3(-7,.8,0),Vector3(7,.8,0),Vector3(0,.8,-17),Vector3(0,.8,17)]:
				var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,.8,0),target,1))
				assert(not hit.is_empty(),"Side rail/end edge safety must remain solid")
			for preset in ["low","medium","high"]:
				GamePreferences.current().data.graphics_preset = preset
				arena.get_node("MountainTemplePass").apply_quality()
				reports[preset] = visible_geometry(arena)
				assert(reports[preset].visible_meshes > 5)
			assert(reports.low.triangles < reports.medium.triangles and reports.medium.triangles < reports.high.triangles)
		arena.queue_free(); await physics_frame; await process_frame
	var reload_arena := ArenaBuilder.new(); root.add_child(reload_arena)
	reload_arena.build(3); reload_arena.build(3)
	await process_frame; await process_frame
	var worlds := reload_arena.find_children("*","WorldEnvironment",true,false)
	assert(worlds.size()==1 and reload_arena.ravine_visual.environment==worlds[0].environment,"Reload must bind the new sky/environment")
	assert(collision_contract(reload_arena).size()==5)
	reload_arena.queue_free(); await physics_frame; await process_frame
	var session := GameSession.current(); session.mode = "reflection"; session.boss_id = "bridge_guardian"
	ArenaBuilder.use_ravine_upgrade = false
	var old_scene = load("res://scenes/bosses/bridge_guardian.tscn").instantiate(); root.add_child(old_scene)
	var original_spawns := [old_scene.player.transform,old_scene.enemy.transform,old_scene.camera.transform]
	old_scene.queue_free(); await physics_frame; await process_frame
	ArenaBuilder.use_ravine_upgrade = true
	var scene = load("res://scenes/bosses/bridge_guardian.tscn").instantiate(); root.add_child(scene)
	assert(original_spawns == [scene.player.transform,scene.enemy.transform,scene.camera.transform],"Player/boss spawns and initial camera must match")
	await physics_frame
	var spawns := [str(scene.player.position),str(scene.enemy.position)]
	var player: Fighter = scene.player; var enemy: Fighter = scene.enemy
	player.training_invulnerable = true; enemy.training_invulnerable = true; enemy.ai_style = "training"
	# Traverse and jump on the real deck using existing player physics.
	scene.set_process(false); player.move_axis = Vector2(1,0)
	for tick in range(60): await physics_frame
	assert(player.position.x > 2 and player.position.x < 5.1)
	player.move_axis = Vector2.ZERO
	assert(player.request_jump())
	for tick in range(15): await physics_frame
	assert(player.position.y > .4)
	for tick in range(75): await physics_frame
	assert(player.position.y < .1)
	player.start_dash(Vector2(-1,0))
	for tick in range(35): await physics_frame
	assert(absf(player.position.x)<5.1)
	# AI steering must find the same clear center lane and avoid the rails.
	enemy.position = Vector3(0,.01,-2); player.position = Vector3(0,.01,2)
	await physics_frame
	assert(EnemyBrain.steer(enemy,Vector2(0,1)).length()>.3)
	for attack in ["thrust","sweep"]:
		player.clear_actions(); enemy.clear_actions()
		player.position = Vector3(0,.01,1); enemy.position = Vector3(0,.01,-1)
		player.move_axis = Vector2.ZERO; enemy.move_axis = Vector2.ZERO
		enemy.start_attack(attack)
		assert(enemy.attack_left > 0,"Bridge attack must start: "+attack)
		for tick in range(90): await physics_frame
		assert(absf(enemy.position.x)<5.1 and absf(enemy.position.z)<14.3)
	assert(NetworkManager.fingerprint()==fingerprint and JSON.stringify(PlayerProgress.current().data)==profile)
	var file := FileAccess.open(OUT+"regression.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"collision_contract":baseline.collision,"collision_bodies":5,"floor_samples":15,"edge_tests":4,"unchanged_other_arenas":[0,1,2,4],"spawns":spawns,"movement_jump_dash_and_steering":"PASS","forced_boss_thrust_and_sweep":"PASS","presets":reports,"fingerprint":fingerprint,"android":"NOT TESTED"},"\t"));file.close()
	print("PASS Ravine Bridge: original 5 collision bodies; 15 floor + 4 edge queries; movement/jump/dash/steering; presets ",reports,"; other arenas and profile unchanged")
	quit()
