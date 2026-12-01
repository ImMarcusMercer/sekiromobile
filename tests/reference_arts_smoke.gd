extends SceneTree

var player: Fighter
var target: Fighter

func _initialize() -> void:
	create_timer(35).timeout.connect(func(): quit(1))
	run.call_deferred()

func simulate(seconds: float) -> void:
	for i in range(ceili(seconds*60)):
		await physics_frame
		player.anim_player.advance(1.0/60)
		player.simulate_step(1.0/60)
		target.anim_player.advance(1.0/60)
		target.simulate_step(1.0/60)

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("reference_arts")
	root.get_node("CombatSound").effects_enabled = false
	var floor_ := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size = Vector3(40,1,40)
	collider.shape = box; floor_.add_child(collider); floor_.position.y = -.5
	root.add_child(floor_)
	player = Fighter.new(); player.is_player = true
	target = Fighter.new(); target.ai_style = "training"; target.ai_clock = 999
	root.add_child(player); root.add_child(target)
	player.opponent = target; target.opponent = player
	player.set_physics_process(false); target.set_physics_process(false)
	player.position = Vector3(0,.01,0); target.position = Vector3(0,.01,-2)
	var progress := PlayerProgress.current()
	progress.data.credits = 500
	assert(progress.purchase_art("mortal_draw") == OK)
	assert(progress.data.credits == 300)
	assert(progress.purchase_art("mortal_draw") == ERR_INVALID_PARAMETER)
	progress.load_profile()
	assert(progress.data.owned_arts.has("mortal_draw"))
	assert(UIIcons.get_icon("mortal_draw").resource_path.ends_with("mortal_draw.svg"))
	GameSession.current().mode = "test"
	GameSession.current().art_slots = ["mortal_draw","",""]
	player.focus = 100
	assert(player.use_art(0) and player.focus == 50)
	await simulate(.80)
	assert(player.arsenal.drawn_blade.visible and not player.katana_model.visible)
	await simulate(1.5)
	var contacts := player.journal.events.filter(func(e): return e.action == "hit_attempt" and e.data.kind == "art_mortal_draw")
	assert(contacts.size() == 2, "Two authored contacts, no additional visual damage")
	assert(target.hp < target.max_hp-130)
	assert(not player.arsenal.drawn_blade.visible and player.arsenal.back_blade.visible)
	assert(not player.use_art(0), "Cooldown enforced")
	player.reset_for_practice(); target.reset_for_practice()
	player.focus = 100
	assert(player.use_art(0))
	await simulate(.20)
	player.receive_attack({"hp":10.0,"posture":1.0},"light",target)
	await simulate(1.5)
	assert(player.arsenal.active_art == "" and not player.arsenal.drawn_blade.visible)
	target.ai_style = "father"
	target.reset_for_practice()
	target.position = Vector3(0,.01,-5)
	assert(BossMoveCatalog.valid("father_dragon_flash"))
	assert(target.move_sequence.begin("father_dragon_flash"))
	assert(target.anim_player.assigned_animation == "arsenal/dragon_flash_slash")
	target.ai_clock = 999
	await simulate(1.30)
	var effects := target.move_sequence.effects
	assert(effects.entries.size() == 2)
	assert(effects.entries[0].tell == .01 and is_equal_approx(effects.entries[1].tell,.33))
	await simulate(3)
	assert(effects.entries.is_empty())
	var shots := target.journal.events.filter(func(e): return e.action == "projectile_spawn")
	assert(shots.size() == 2)
	assert(NetworkManager.compatibility_rules().arsenal_timing.mortal_draw_second_contact == 1.25)
	print("PASS Mortal Draw purchase/save/icon, focus/cooldown, two contacts, cancellation/carry; Father Dragon Flash two scheduled wind waves")
	quit()
