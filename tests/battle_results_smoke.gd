extends SceneTree
class ResultMenu:
	extends Node
	var reached_main := false
	func show_main() -> void: reached_main = true
var scene: Node
func _initialize() -> void:
	create_timer(100).timeout.connect(func(): quit(1))
	run.call_deferred()
func settle(n := 5) -> void:
	for i in range(n): await process_frame
func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("battle_results")
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	var session := GameSession.current(); var progress := PlayerProgress.current()
	assert(BattleResults.duration(151.3) == "02:31.3")
	assert(BattleResults.duration(59.99) == "01:00.0")
	session.start_campaign_stage(1); await settle(); scene = current_scene
	scene.fight_seconds = 151.3; scene.perfect_deflects = 4; scene.result_counts = {"MIKIRI":2,"HEAD STOMP":1}; scene.damage_taken = 600; scene.damage_sources = {"thrust":400,"sweep":200}
	scene.show_results(true); await settle()
	var rewards: Dictionary = progress.data.duplicate(true)
	assert(scene.results_panel.snapshot.rewards.size() == 3)
	assert(scene.results_panel.snapshot.stats[0].value == "02:31.3")
	assert(scene.results_panel.snapshot.stats[2].value == 3)
	assert(scene.results_panel.snapshot.analysis.contains("Thrust"))
	assert(scene.results_panel.snapshot.progress.contains("Progress saved"))
	assert(scene.game_over and scene.player.combat_locked and scene.enemy.combat_locked)
	assert(not scene.dialogue.visible)
	GamePreferences.current().data.pause_unfocused = true
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not paused, "Returning to results must not leave an automatic pause overlay")
	GamePreferences.current().data.pause_unfocused = false
	var vitality: float = scene.player.hp
	scene.player.receive_attack({"hp":500,"posture":500},"light",scene.enemy)
	assert(scene.player.hp == vitality)
	scene.show_results(true); await settle(); assert(progress.data == rewards)
	assert(scene.results_panel.ready_actions)
	scene.results_panel.activate("details"); assert(scene.results_panel.expanded.visible)
	await settle()
	assert(scene.results_panel.scroll.scroll_vertical > 0, "Details must scroll into view immediately")
	scene.results_panel.activate("details"); assert(not scene.results_panel.expanded.visible)
	# Save failure must not claim success or grant a second award.
	session.start_campaign_stage(2); await settle(); scene = current_scene
	progress.save_path = "user://nonexistent_results_parent/profile.json"
	var before_failure: Dictionary = progress.data.duplicate(true)
	scene.show_results(true); await settle()
	assert(scene.results_panel.snapshot.save_failed and not scene.results_next.visible)
	assert(not scene.results_panel.snapshot.has("progress") and progress.data == before_failure)
	progress.save_path = "user://results_repaired_profile.json"
	scene.show_results(true); await settle()
	assert(not scene.results_panel.snapshot.save_failed and scene.results_panel.snapshot.progress.contains("Progress saved"))
	# Practice/demo cannot alter owned supplies or progress.
	session.start_demo("dusk_father"); await settle(); scene = current_scene
	var saved: Dictionary = progress.data.duplicate(true)
	scene.show_results(false); await settle()
	assert(scene.results_title.text == "DEFEATED" and scene.results_panel.snapshot.rewards.is_empty())
	assert(scene.results_panel.snapshot.identity.contains("Presentation"))
	assert(progress.data == saved)
	# Navigation may fire only once, including repeated touches.
	var navigation := []; scene.results_panel.action_requested.connect(func(id): navigation.append(id))
	scene.results_panel.action_requested.disconnect(scene.result_action)
	scene.results_panel.activate("menu"); scene.results_panel.activate("menu")
	assert(navigation == ["menu"])
	# Final campaign has no phantom next stage; replay first-clear grants nothing.
	progress.data.cleared_stages = range(1,54); session.start_campaign_stage(54); await settle(); scene = current_scene
	scene.show_results(true); await settle()
	assert(not scene.results_next.visible and scene.results_panel.snapshot.progress.contains("Campaign complete"))
	var completed: Dictionary = progress.data.duplicate(true)
	scene.show_results(true); await settle(); assert(progress.data == completed)
	var navigation_menu := ResultMenu.new(); root.add_child(navigation_menu)
	var practice_world := NetworkPracticeWorld.new(); practice_world.network = NetworkManager.current()
	var practice_view := NetworkPracticeView.new(); practice_view.world = practice_world; practice_view.menu_scene = navigation_menu
	practice_view.result_navigation("retry"); await settle()
	assert(not navigation_menu.reached_main and NetworkManager.current().state == "idle")
	practice_view.result_navigation("menu"); await settle()
	assert(navigation_menu.reached_main)
	practice_view.free(); practice_world.free(); navigation_menu.queue_free()
	print("PASS results: actual rewards, deduplication, save failure/retry, stats, coaching, final stage, frozen combat, practice isolation, navigation guard")
	quit()
