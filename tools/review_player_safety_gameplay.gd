extends SceneTree

const OUT:="res://docs/player_safety_revision_evidence/"
var model:="samurai"

func _initialize() -> void:
	if "--original" in OS.get_cmdline_user_args():model="original"
	create_timer(180).timeout.connect(func():quit(1))
	if "--maps" in OS.get_cmdline_user_args():maps.call_deferred()
	else:run.call_deferred()

func prepare() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("player_safety_gameplay_"+model)
	root.get_node("CombatSound").effects_enabled=false
	root.size=Vector2i(1280,720);root.content_scale_size=root.size
	DirAccess.make_dir_recursive_absolute(OUT)

func shot(name_:String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name_+".png")

func run() -> void:
	prepare()
	var session:=GameSession.current();session.mode="sandbox"
	session.sandbox_config.player=model;session.sandbox_config.opponent="dusk_father"
	session.sandbox_config.arena=1;session.sandbox_config.arts=["one_mind","",""]
	session.sandbox_config.behavior="idle"
	var scene=load("res://scenes/FreeTraining.tscn").instantiate();root.add_child(scene)
	scene.set_sandbox_open(false);scene.set_process(false)
	var player:Fighter=scene.player;var enemy:Fighter=scene.enemy
	enemy.ai_style="training";enemy.enemy_ai=null;player.focus=100
	player.position=Vector3(0,.2,0);enemy.position=Vector3(0,.2,-4)
	player.visual.rotation.y=0;enemy.visual.rotation.y=PI
	var layer:=CanvasLayer.new();root.add_child(layer)
	var label:=Label.new();layer.add_child(label);label.position=Vector2(24,75);label.add_theme_font_size_override("font_size",21);label.add_theme_color_override("font_outline_color",Color.BLACK);label.add_theme_constant_override("outline_size",5)
	for tick in range(20):await physics_frame
	assert(player.use_art(0))
	var late_at:=0.0;var opening:=0.0;var finished:=false
	for frame in range(900):
		await physics_frame
		player.move_axis=Vector2(.30,0) if frame<100 else Vector2.ZERO
		var caption:="HOLD / MOVE SLOWLY"
		if frame==120:assert(player.arsenal.release(0))
		if frame in range(120,249):
			caption="DASH + UPWARD DRAW / PAUSE / SIX RAPID CUTS"
		if frame in range(249,420):caption="1.5 SECOND FOLLOW-UP WINDOW"
		if frame==333:
			late_at=player.arsenal.elapsed-PlayerArsenal.ONE_MIND_BURST_END
			player.command("light_down")
		if frame==335:player.command("light_up")
		if player.attack_kind=="art_one_mind_finish" and player.attack_left>0:caption="LATE FOLLOW-UP / SIDEWAYS SLASH + DASH";finished=true
		if frame==410:opening=player.arsenal.opening_distance
		if frame==420:
			player.reset_for_practice();enemy.reset_for_practice()
			player.position=Vector3(0,.2,0);enemy.position=Vector3(0,.2,-3)
			enemy.ai_style="training";enemy.enemy_ai=null;player.visual.rotation.y=0
		if frame==430:player.command("light_down")
		if frame==485:player.command("light_up")
		if frame in range(420,550):caption="THRUST / TURNED TORSO, FRONT GRIPS"
		if frame==550:player.base_character.pose_driver.guard_side_override=1;player.begin_guard()
		if frame==620:player.base_character.pose_driver.guard_side_override=-1
		if frame in range(550,690):caption="DIRECTIONAL GUARDS / NATIVE HAND SHAPE"
		if frame==690:player.end_guard()
		if frame in range(720,840):player.move_axis=Vector2(.4,0);caption="WALK / FREE HAND CLEAR OF SHEATH"
		if frame>=840:caption="RELAXED LEFT HAND / NO DOUBLE REST ROTATION"
		scene.camera.position=player.position+Vector3(3.8,2.8,5.1);scene.camera.look_at(player.position+Vector3(0,1.45,-.4));scene.camera.fov=51
		label.text=model.to_upper()+" / "+caption
		if frame in [143,240,330,349,442,467,590,660,870]:
			await shot(model+"-gameplay-"+str(frame))
	assert(finished and late_at>1.3 and late_at<1.51 and opening>.75)
	var file:=FileAccess.open(OUT+model+"-gameplay.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"model":model,"late_followup_after_burst_s":late_at,"opening_dash_m":opening,"finisher_executed":finished,"fingerprint":NetworkManager.fingerprint(),"capture":"Actual Godot fixed 60 Hz; normal-speed playback; not a phone benchmark"},"\t"));file.close()
	scene.queue_free();layer.queue_free();await process_frame;await process_frame
	print("PASS in-engine player safety revision / ",model," late follow-up=",late_at)
	quit()

func maps() -> void:
	prepare();GamePreferences.current().data.downloaded_boss_models=true
	var bosses:=["last_oath","marsh_colossus","mist_sentinel","bridge_guardian","dusk_father","twin_beasts"]
	for index in range(bosses.size()):
		var session:=GameSession.current();session.mode="reflection";session.boss_id=bosses[index]
		var scene=load("res://scenes/bosses/"+bosses[index]+".tscn").instantiate();root.add_child(scene)
		scene.set_process(false);scene.player.set_physics_process(false);scene.enemy.set_physics_process(false)
		for tick in range(6):await process_frame
		await shot("arena-"+str(index)+"-gameplay")
		for child in scene.get_children():
			if child is CanvasLayer:child.hide()
		scene.camera.position=Vector3(25,17,27);scene.camera.look_at(Vector3(0,0,0))
		await shot("arena-"+str(index)+"-boundaries")
		scene.queue_free();await process_frame;await process_frame
	print("PASS six current map safety views")
	quit()
