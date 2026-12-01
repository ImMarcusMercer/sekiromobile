extends SceneTree

const OUT := "res://docs/maps_pass2_evidence/"
const BOSSES := ["last_oath","marsh_colossus","mist_sentinel","bridge_guardian","dusk_father","twin_beasts"]
const IDS := ["ember_rooftop","reed_field","celestial_court","ravine_bridge","echo_monastery","hunt_ground"]
var before := false
var record := false
var selected := -1
var preset := "high"
var pass2 := false

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--pass2": pass2=true
		if arg=="--legacy": before=true
		if arg=="--record": record=true
		if arg.begins_with("--map="): selected=int(arg.get_slice("=",1))
		if arg.begins_with("--preset="): preset=arg.get_slice("=",1)
	preload("res://scripts/environments/map_art_pass2.gd").preview_enabled=pass2
	ArenaBuilder.use_map_upgrade=not before
	ArenaBuilder.use_edge_safety=not before
	create_timer(240).timeout.connect(func(): quit(1))
	run.call_deferred()

func contract(arena: Node) -> Array:
	var rows := []
	for body in arena.find_children("*","StaticBody3D",true,false):
		for child in body.get_children():
			if child is CollisionShape3D: rows.append({"position":str(body.position),"rotation":str(body.rotation),"shape":str(child.shape.size),"offset":str(child.position),"layer":body.collision_layer,"mask":body.collision_mask})
	rows.sort_custom(func(a,b):return JSON.stringify(a)<JSON.stringify(b))
	return rows

func shot(path_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+path_+".png")

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("maps_review")
	root.get_node("CombatSound").effects_enabled=false
	GamePreferences.current().data.downloaded_boss_models=true
	GamePreferences.current().data.advanced_enemy_ai=true
	GamePreferences.current().data.expanded_boss_weapons=true
	root.size=Vector2i(1280,720); root.content_scale_size=root.size
	GamePreferences.current().data.merge(GraphicsQuality.PRESETS[preset],true)
	GamePreferences.current().data.graphics_preset=preset
	root.get_node("Graphics").apply()
	DirAccess.make_dir_recursive_absolute(OUT)
	var reports := {}
	for index in range(6):
		if selected>=0 and index!=selected:continue
		var session := GameSession.current();session.mode="reflection";session.boss_id=BOSSES[index];session.dev_boss_test=true
		var scene = load("res://scenes/bosses/"+BOSSES[index]+".tscn").instantiate();root.add_child(scene)
		for tick in range(4):await physics_frame
		scene.set_process(false);scene.player.set_physics_process(false);scene.enemy.set_physics_process(false)
		for tick in range(12):await process_frame
		var prefix: String=IDS[index]+("-pass2-" if pass2 else "-baseline-")+preset
		await shot(prefix+"-gameplay")
		reports[IDS[index]]={"collision":contract(scene.arena),"spawns":[str(scene.player.transform),str(scene.enemy.transform)],"camera":str(scene.camera.transform),"fingerprint":NetworkManager.fingerprint()}
		reports[IDS[index]].render={"adapter":RenderingServer.get_video_adapter_name(),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"texture_bytes_whole_process":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"scope":"Stationary scene counters, not an FPS benchmark. Includes characters and UI."}
		var visible_layers:Array[CanvasLayer]=[]
		for child in scene.get_children():
			if child is CanvasLayer:
				if child.visible:visible_layers.append(child)
				child.hide()
		var views := [["wide",Vector3(21,13,25),Vector3(0,1,-5)],["architecture",Vector3(6,4,-8),Vector3(0,4,-24)],["reverse",Vector3(-7,4,-8),Vector3(0,3,28)]]
		if index==3: views.append(["ravine",Vector3(0,-10,8),Vector3(0,-32,-12)])
		if index==3: views.append(["gorge-course",Vector3(-3,-16,0),Vector3(-85,-40,0)])
		for view in views:
			scene.camera.position=view[1];scene.camera.look_at(view[2])
			for tick in range(6):await process_frame
			await shot(prefix+"-"+view[0])
		if record:
			for child in visible_layers:child.show()
			assert(not scene.pause_layer.visible)
			scene.set_process(true);scene.player.set_physics_process(true);scene.enemy.set_physics_process(true)
			scene.player.training_invulnerable=true;scene.enemy.training_invulnerable=true
			var distance:=0.0;var previous:Vector3=scene.player.position;var attacks:={};var enemy_attacks:={}
			for frame in range(720):
				await physics_frame
				distance+=scene.player.position.distance_to(previous);previous=scene.player.position
				if scene.player.attack_left>0:attacks[scene.player.attack_kind]=true
				if scene.enemy.attack_left>0:enemy_attacks[scene.enemy.attack_kind]=true
				var incoming:bool=scene.enemy.attack_left>0 and scene.enemy.attack_impact_left>0 and scene.enemy.attack_impact_left<.14
				scene.set_guard_source("review",incoming)
				if frame%100==40 and not incoming:scene.player.command("heavy")
				if frame%125==70:scene.player.command("light_down")
				if frame%125==73:scene.player.command("light_up")
				scene.joystick.value=Vector2(sin(frame*.025)*.25,cos(frame*.017)*.14)
				if frame==420:scene.toggle_lock_on()
				if frame>420:scene.orbit_camera(Vector2(.55,0))
				if index==5 and frame==360:
					assert(scene.advance_wave());scene.enemy.training_invulnerable=true
					reports[IDS[index]].staged_wave_transition={"frame":frame,"wave":scene.wave_index,"model_role":scene.enemy.get_meta("boss_model_role","")}
				if scene.game_over:break
			reports[IDS[index]].combat={"movement_m":distance,"player_attacks":attacks.keys(),"enemy_attacks":enemy_attacks.keys(),"perfect_deflects":scene.perfect_deflects,"capture":"Fixed 60 Hz; normal-speed playback, not a benchmark"}
		scene.queue_free();await physics_frame;await process_frame
	var file:=FileAccess.open(OUT+("pass2-" if pass2 else "baseline-")+preset+("-"+str(selected) if selected>=0 else "")+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(reports,"\t"));file.close()
	print("PASS actual map captures / before=",before," preset=",preset," selected=",selected)
	quit()
