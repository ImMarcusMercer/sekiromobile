extends SceneTree

func _initialize() -> void:
	create_timer(180).timeout.connect(func():quit(1))
	run.call_deferred()

func ticks(count:int) -> void:
	for tick in range(count):await physics_frame

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("arena_safety")
	root.get_node("CombatSound").effects_enabled=false
	var player:=Fighter.new();player.is_player=true;player.use_profile_character=false;root.add_child(player);player.set_physics_process(false)
	var results:=[]
	for index in range(6):
		var world:=Node3D.new();root.add_child(world)
		var safety:ArenaSafety
		if index<5:
			var arena:=ArenaBuilder.new();world.add_child(arena);arena.build(index)
			safety=arena.get_node("ArenaFallProtection")
		else:
			var floor_:=StaticBody3D.new();var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(30,1,30);col.shape=box;floor_.add_child(col);floor_.position.y=-.5;world.add_child(floor_)
			safety=ArenaSafety.new();safety.configure(5);world.add_child(safety)
		await ticks(2)
		var half:Vector2=ArenaSafety.HALF_EXTENTS[index]
		for edge in ArenaSafety.EDGES:
			var across:bool=edge in ["north","south"]
			var direction:=Vector3(0,0,-1 if edge=="north" else 1) if across else Vector3(-1 if edge=="west" else 1,0,0)
			var extent:float=half.y if across else half.x
			var query:=PhysicsRayQueryParameters3D.create(Vector3(0,4,0),Vector3(0,4,0)+direction*(extent+2),1)
			var hit:=root.get_world_3d().direct_space_state.intersect_ray(query)
			if index==3 and not across:
				assert(hit.is_empty(),"Intentional bridge cliffs must not receive a high wall")
				continue
			assert(not hit.is_empty() and hit.collider.get_meta("fall_protection",false))
			player.clear_actions();player.position=direction*(extent-1.6)+Vector3.UP*.2;player.velocity=Vector3.ZERO
			player.move_axis=Vector2(direction.x,direction.z);player.set_physics_process(true)
			await ticks(30)
			assert(player.request_jump());await ticks(10)
			assert(player.start_dash(Vector2(direction.x,direction.z)));await ticks(35)
			player.set_physics_process(false)
			assert(player.position.dot(direction)<extent-.15 and player.position.y>-.2,"Jump/dash crossed protected edge")
		for quality in ["low","medium","high"]:
			GamePreferences.current().data.graphics_preset=quality;safety.install_visuals()
			assert(safety.get_children().filter(func(n):return n is StaticBody3D).size()==(2 if index==3 else 4))
			if index in [1,2,5]:
				var batches:=safety.visuals.find_children("*","MultiMeshInstance3D",true,false)
				assert(not batches.is_empty() and batches[0].multimesh.instance_count>8)
			await process_frame
		results.append({"arena":index,"protected_edges":2 if index==3 else 4,"intentional_edges":safety.intentional_edges.duplicate(),"jump_dash":"PASS","presets":"PASS"})
		player.position=Vector3.ZERO;world.queue_free();await ticks(1);await process_frame
	player.queue_free()
	var file:=FileAccess.open("res://docs/player_safety_revision_evidence/arena-checks.json",FileAccess.WRITE);file.store_string(JSON.stringify({"height_m":ArenaSafety.HEIGHT,"cases":results,"android":"UNTESTED"},"\t"));file.close()
	print("PASS all five arena safety profiles and online practice; real jump/dash blocked; bridge cliffs open; preset bodies stable")
	quit()
