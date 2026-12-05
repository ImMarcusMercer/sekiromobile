extends SceneTree

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("art_preview_evidence")
	root.get_node("CombatSound").effects_enabled = false
	root.content_scale_size = Vector2i(1280,720)
	var folder := "res://docs/art_preview_evidence/"
	DirAccess.make_dir_recursive_absolute(folder)
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	for i in range(20): await process_frame
	var observations := []
	for id in ["spear_pierce","hammer_quake","one_mind","mortal_draw","flowing_edge"]:
		GameSession.current().base_character_choice = "samurai" if id in ["one_mind","mortal_draw"] else "original"
		menu.show_store("arts")
		for i in range(8): await process_frame
		menu.start_art_preview(id)
		var demo = menu.art_demo
		var peak_effects := 0
		for frame in range(180):
			await process_frame
			peak_effects = maxi(peak_effects,menu.stage_root.get_child_count()-demo.retained_nodes.size()-2)
			if frame in [8,20,35,74,103]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(folder+id+"-%03d.png" % frame)
			if demo.completed:
				for i in range(12): await process_frame
				break
		assert(demo.started and demo.completed)
		observations.append({"art":id,"character":demo.actor.base_character_model,"peak_effect_nodes":peak_effects,"completed":demo.completed,"runtime_clip":str(demo.actor.anim_player.assigned_animation),"journal":demo.actor.journal.events})
	var file := FileAccess.open(folder+"observations.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"capture":"Godot GL Compatibility, live action simulation, fixed-step MovieWriter; not an Android benchmark","observations":observations},"\t"))
	print("PASS rendered Art previews: five in-game sequences, both models, actual simulation/effects")
	menu.queue_free(); await process_frame; quit()
