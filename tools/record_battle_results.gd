extends SceneTree
var scene: Node
var checks := []
func _initialize() -> void: run.call_deferred()
func settle(n := 12) -> void:
	for i in range(n): await process_frame
func capture(id: String) -> void:
	await settle()
	var panel: BattleResults = scene.results_panel
	var bounds := root.get_visible_rect()
	if not bounds.encloses(panel.card.get_global_rect()):
		print("FAILED LAYOUT ",id," ",panel.card.get_global_rect())
		for node in panel.column.get_children(): print(node.name," ",node.size," min ",node.get_combined_minimum_size()," visible ",node.visible)
		quit(1); return
	for button in [panel.next_button,panel.retry_button,panel.retry_save,panel.menu_button,panel.details_button,panel.selection_button,panel.replay_button]:
		if button.visible: assert(bounds.encloses(button.get_global_rect()),button.text+str(button.get_global_rect()))
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/battle_results_evidence/"+id+".png")
	checks.append({"capture":id,"viewport":str(root.size),"passed":true})
func fixture() -> void:
	scene = current_scene
	scene.player.set_physics_process(false); scene.enemy.set_physics_process(false)
	scene.fight_seconds = 151.3; scene.perfect_deflects = 4; scene.result_counts = {"MIKIRI":2,"HEAD STOMP":1}
	scene.damage_taken = 600; scene.damage_sources = {"father_backstab":400,"sweep":200}
func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("results_capture")
	root.content_scale_size = Vector2i(1280,720); root.size = Vector2i(1280,720)
	var session := GameSession.current(); var progress := PlayerProgress.current()
	GamePreferences.current().data.controls_tutorial_dismissed = true
	session.start_campaign_stage(1); await settle(); fixture()
	# Real elimination -> existing final execution -> delayed presentation.
	scene.enemy.hearts = 1; scene.enemy.hp = 0; scene.enemy.lose_heart()
	await create_timer(4.0).timeout
	await capture("campaign-victory")
	scene.results_panel.activate("details"); await capture("battle-details")
	session.start_campaign_stage(2); await settle(); fixture()
	scene.player.hearts = 1; scene.player.hp = 0; scene.player.lose_heart()
	await create_timer(1.2).timeout
	await capture("campaign-defeat")
	session.unlocked_bosses.append("dusk_father"); session.mode = "reflection"; session.boss_id = "dusk_father"
	change_scene_to_file(session.reflection_scene("dusk_father")); await settle(); fixture()
	scene.show_results(true); await create_timer(1.0).timeout; await capture("reflection-victory")
	scene.show_results(false); await settle(); await capture("reflection-defeat")
	session.start_demo("dusk_father"); await settle(); fixture()
	scene.show_results(false); await create_timer(1.0).timeout; await capture("demo-defeat")
	for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2400,1080),Vector2i(2340,1080)]:
		root.size = dimensions; await capture("mobile-%dx%d" % [dimensions.x,dimensions.y])
	root.size = Vector2i(1280,720)
	for quality in ["low","medium","high"]:
		GraphicsQuality.set_preset(quality)
		scene.arena.build(scene.arena_index)
		await capture("quality-"+quality)
	progress.data.cleared_stages = range(1,54); session.start_campaign_stage(54); await settle(); fixture()
	scene.show_results(true); await create_timer(1.0).timeout; await capture("campaign-complete")
	session.start_gauntlet(["dusk_father","last_oath"]); await settle(); fixture()
	scene.show_results(true); await create_timer(1.0).timeout; await capture("trial-round")
	var file := FileAccess.open("res://docs/battle_results_evidence/layout-checks.json",FileAccess.WRITE); file.store_string(JSON.stringify(checks,"\t"))
	print("PASS results graphical captures: ",checks.size()," layouts/modes; actual elimination transitions")
	quit()
