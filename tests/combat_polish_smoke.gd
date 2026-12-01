extends SceneTree

var player: Fighter
var enemy: Fighter
func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	run.call_deferred()

func outcome(polish: bool, art: String) -> Dictionary:
	CombatChoreography.enabled = polish
	for actor in [player,enemy]:
		actor.reset_for_practice(); actor.set_physics_process(false); actor.ai_clock = 999
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		actor.journal.events.clear(); actor.journal.elapsed = 0
	player.position = Vector3(0,.01,0); enemy.position = Vector3(0,.01,-2.6)
	player.visual.rotation.y = 0; enemy.visual.rotation.y = PI
	player.rng.seed = 2345; enemy.rng.seed = 5432; player.focus = 100
	enemy.ai_style = "training"; enemy.enemy_ai = null
	GameSession.current().art_slots = [art,"",""]
	assert(player.use_art(0))
	if art == "one_mind": assert(player.command("art_release",{"slot":0}))
	for tick in range(245 if art=="one_mind" else 150):
		await physics_frame
		if tick == 200 and art == "one_mind": player.command("light_down")
		player.anim_player.advance(1.0/60); enemy.anim_player.advance(1.0/60)
		player.simulate_step(1.0/60); enemy.simulate_step(1.0/60)
	var events := []
	for event in player.journal.events:
		if event.action in ["art_pulse","hit_attempt","one_mind_finish_begin"]:
			events.append({"action":event.action,"time":snappedf(event.time,.0001),"data":event.data})
	return {"hp":enemy.hp,"posture":enemy.posture,"focus":player.focus,"hearts":enemy.hearts,"events":events,"position":player.position}

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("combat_polish")
	root.get_node("CombatSound").effects_enabled = false; GameSession.current().mode = "test"
	var floor_ := StaticBody3D.new(); var col := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(40,1,40); col.shape = box; floor_.add_child(col); floor_.position.y = -.5; root.add_child(floor_)
	enemy = Fighter.new(); root.add_child(enemy)
	for model in ["original","samurai"]:
		player = Fighter.new(); player.is_player = true; player.use_profile_character = false; player.base_character_model = model; root.add_child(player)
		player.opponent = enemy; enemy.opponent = player
		for art in ["one_mind","mortal_draw"]:
			var before := await outcome(false,art)
			var after := await outcome(true,art)
			# Resting contacts can settle by sub-millimetres between resets.
			assert(before.position.distance_to(after.position) < .005)
			before.erase("position"); after.erase("position")
			for field in before:
				assert(before[field] == after[field],"Authored presentation changed "+field+" / "+model+" / "+art+str([before[field],after[field]]))
		player.queue_free(); await process_frame
	print("PASS both rigs: identical damage, posture, focus, hearts, contact times/count and root position with choreography on/off")
	CombatChoreography.enabled = true
	var fingerprint := NetworkManager.fingerprint()
	CombatChoreography.enabled = false
	assert(NetworkManager.fingerprint() == fingerprint)
	CombatChoreography.enabled = true
	for preset in ["low","medium","high"]:
		GamePreferences.current().data.merge(GraphicsQuality.PRESETS[preset],true)
		for i in range(40): CombatContactPool.emit_contact(root,Vector3(i%3,1,0),"DEFLECT")
		var pool := root.get_node("CombatContactPool") as CombatContactPool
		assert(pool.slots.size() == CombatContactPool.CAPACITY)
		pool._process(.65)
		for slot in pool.slots: assert(not slot.pivot.visible)
		assert(NetworkManager.fingerprint() == fingerprint)
	print("PASS three graphics presets: fixed 12-slot contact pool, cleanup and presentation-independent network fingerprint")
	assert(CombatRules.DEFLECT_WINDOW == .18 and CombatRules.HEAD_STOMP_POSTURE == 90)
	var rules := NetworkManager.compatibility_rules()
	assert(rules.sweep_revision.first_jump_posture == 0 and rules.sweep_revision.head_bounce > 1)
	print("PASS explicit sweep revision fingerprinted; existing RPC/schema contract retained")
	quit()
