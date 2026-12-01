extends SceneTree

const BOSSES := ["last_oath","marsh_colossus","mist_sentinel","bridge_guardian","dusk_father","twin_beasts"]
const IDS := ["ember_rooftop","reed_field","celestial_court","ravine_bridge","echo_monastery","hunt_ground"]
var report := {}

func _initialize() -> void:
	create_timer(240).timeout.connect(func():quit(1))
	check.call_deferred()

func contract(arena: Node) -> Array:
	var rows := []
	for body in arena.find_children("*","StaticBody3D",true,false):
		for child in body.get_children():
			if child is CollisionShape3D:rows.append({"position":str(body.position),"rotation":str(body.rotation),"shape":str(child.shape.size),"offset":str(child.position),"layer":body.collision_layer,"mask":body.collision_mask})
	rows.sort_custom(func(a,b):return JSON.stringify(a)<JSON.stringify(b))
	return rows

func stats(visual: Node3D) -> Dictionary:
	var triangles:=0;var meshes:=0
	for node in visual.find_children("*","GeometryInstance3D",true,false):
		if node is MeshInstance3D and node.visible:
			triangles+=int(node.mesh.get_faces().size()/3);meshes+=1
		elif node is MultiMeshInstance3D:
			triangles+=int(node.multimesh.mesh.get_faces().size()/3)*node.multimesh.instance_count;meshes+=1
	return {"triangles":triangles,"batches":meshes,"texture_resolution":visual.texture_size}

func ticks(count: int) -> void:
	for tick in range(count):await physics_frame

func check() -> void:
	preload("res://scripts/environments/map_art_pass2.gd").preview_enabled=true
	ArenaBuilder.use_edge_safety=false # Historical collision baseline, plus separate unchanged safety checks.
	preload("res://tests/oath_test_fixture.gd").isolate("all_maps_revision")
	root.get_node("CombatSound").effects_enabled=false
	var profile:=JSON.stringify(PlayerProgress.current().data)
	var fingerprint:=NetworkManager.fingerprint()
	var baseline:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/maps_revision_evidence/baseline.json"))
	for value in baseline.values():
		for shape in value.collision:shape.layer=int(shape.layer);shape.mask=int(shape.mask)
	for index in range(6):
		var session:=GameSession.current();session.mode="reflection";session.boss_id=BOSSES[index];session.dev_boss_test=true
		ArenaBuilder.use_map_upgrade=false
		var old_scene=load("res://scenes/bosses/"+BOSSES[index]+".tscn").instantiate();root.add_child(old_scene)
		var starts:=[old_scene.player.transform,old_scene.enemy.transform,old_scene.camera.transform]
		var mechanics:Dictionary=old_scene.encounter.duplicate(true)
		old_scene.queue_free();await ticks(1);await process_frame
		ArenaBuilder.use_map_upgrade=true
		var scene=load("res://scenes/bosses/"+BOSSES[index]+".tscn").instantiate();root.add_child(scene)
		assert(starts==[scene.player.transform,scene.enemy.transform,scene.camera.transform],"Initial transforms changed: "+IDS[index])
		assert(scene.encounter==mechanics,"Encounter/hazards changed")
		assert(contract(scene.arena)==baseline[IDS[index]].collision,"Collision changed: "+IDS[index])
		assert(scene.arena.find_children("*","NavigationRegion3D",true,false).is_empty())
		var visual:Node3D=scene.arena.map_visual
		assert(visual.art_pass2!=null and visual.art_pass2.get_child_count()>0)
		if index==0:
			var fallback:Array=visual.art_pass2.load_module("pine","missing_variant")
			var fallback_triangles:=0
			for part in fallback:fallback_triangles+=int(part.mesh.get_faces().size()/3)
			var modules:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/environments/map_pass2/geometry-report.json"))
			assert(fallback_triangles==int(modules.pine.low.triangles),"Missing variant must fall back to Low, never High")

		assert(visual.map_id==IDS[index])
		assert(visual.find_children("*","CollisionObject3D",true,false).is_empty(),"Art must not introduce collision")
		var presets:={}
		for preset in ["low","medium","high"]:
			GamePreferences.current().data.merge(GraphicsQuality.PRESETS[preset],true);GamePreferences.current().data.graphics_preset=preset;visual.apply_quality()
			await ticks(1);await process_frame
			presets[preset]=stats(visual)
			assert(presets[preset].texture_resolution==(512 if preset=="low" else 1024))
			assert(contract(scene.arena)==baseline[IDS[index]].collision)
			var wood:StandardMaterial3D=visual.material_cache.get("WeatheredTimber")
			assert(wood!=null and wood.albedo_texture.get_width()==presets[preset].texture_resolution)
			assert(wood.normal_texture!=null and wood.roughness_texture!=null and wood.ao_texture!=null)
		assert(presets.low.triangles<presets.medium.triangles and presets.medium.triangles<presets.high.triangles)
		scene.set_process(false);scene.encounter_mechanics.set_process(false)
		var player:Fighter=scene.player;var enemy:Fighter=scene.enemy
		player.training_invulnerable=true;enemy.training_invulnerable=true;enemy.ai_style="training";enemy.enemy_ai=null
		player.position=Vector3(0,.2,2);enemy.position=Vector3(0,.2,-6)
		player.move_axis=Vector2.ZERO;await ticks(30)
		var floor_hit:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,2,0),Vector3(0,-1,0),1))
		assert(not floor_hit.is_empty())
		assert(absf(floor_hit.position.y-(-.02 if index in [1,5] else 0.0))<.001)
		player.move_axis=Vector2(1,0);await ticks(40);assert(player.position.x>1.5)
		player.move_axis=Vector2.ZERO;assert(player.request_jump());await ticks(15);assert(player.position.y>.4)
		await ticks(55)
		var old_x:=player.position.x;assert(player.start_dash(Vector2(-1,0)));await ticks(35);assert(player.position.x<old_x-.5)
		for attack in ["thrust","sweep"]:
			player.reset_for_practice();enemy.reset_for_practice();player.position=Vector3(0,.2,0);enemy.position=Vector3(0,.2,-2.2)
			player.move_axis=Vector2.ZERO;player.visual.rotation.y=0;enemy.visual.rotation.y=PI
			enemy.start_attack(attack);assert(enemy.attack_left>0)
			await ticks(90)
			assert(not player.journal.events.filter(func(e):return e.action=="incoming" and e.data.kind==attack).is_empty(),"Attack contact failed: "+IDS[index]+attack)
		if index==5:
			var point:Vector3=enemy.position
			assert(scene.advance_wave());await ticks(1)
			assert(scene.wave_index==1 and scene.enemy.get_meta("beast_wave")==1)
			assert(not scene.advance_wave(),"Must preserve two sequential supported beasts")
			assert(scene.arena.map_visual.map_id=="hunt_ground")
			report[IDS[index]]={"sequential_waves":"PASS","second_beast_spawn":str(point)}
		else:report[IDS[index]]={}
		report[IDS[index]].merge({"collision":"UNCHANGED","collision_shapes":contract(scene.arena).size(),"initial_transforms":"UNCHANGED","encounter_and_hazards":"UNCHANGED","floor_move_jump_dash":"PASS","thrust_and_sweep_contacts":"PASS","presets":presets})
		print("PASS map ",IDS[index]," ",presets)
		scene.queue_free();await ticks(1);await process_frame
	# A same-frame rebuild must bind new resources, not old queued sky/geometry.
	var arena:=ArenaBuilder.new();root.add_child(arena);arena.build(3);arena.build(0)
	await process_frame;await process_frame
	assert(arena.map_visual.environment==arena.find_children("*","WorldEnvironment",true,false)[0].environment)
	assert(arena.get_children().filter(func(node):return node.get_script()==load("res://scripts/environments/authored_map_visual.gd")).size()==1)
	arena.queue_free();await ticks(1);await process_frame
	assert(NetworkManager.fingerprint()==fingerprint and JSON.stringify(PlayerProgress.current().data)==profile)
	var file:=FileAccess.open("res://docs/maps_pass2_evidence/regression.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"maps":report,"fingerprint":fingerprint,"profile":"UNCHANGED","same_frame_reload":"PASS","android":"NOT TESTED"},"\t"));file.close()
	print("PASS all Pass 2 previews: collision, transforms, presets, movement, contacts, beast sequence, reload, profile and combat fingerprint")
	quit()

