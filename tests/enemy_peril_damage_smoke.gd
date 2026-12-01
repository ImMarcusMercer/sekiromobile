extends SceneTree

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("enemy_peril_damage")
	root.get_node("CombatSound").effects_enabled = false
	var enemy := Fighter.new(); enemy.ai_style = "training"
	var player := Fighter.new(); player.is_player = true
	root.add_child(enemy); root.add_child(player)
	enemy.opponent = player; player.opponent = enemy
	enemy.set_physics_process(false); player.set_physics_process(false)
	var ordinary := RandomNumberGenerator.new()
	var peril := RandomNumberGenerator.new()
	for kind in ["thrust","charged","art_gale","art_spear_pierce","art_spear_drive","sweep","art_spear_reaping","art_hammer_quake","spin","grab","lightning","ring_burst","light","wind_bolt","father_backstab"]:
		var profile := CombatRules.attack_profile(kind)
		var before := profile.duplicate(true)
		for sample in range(100):
			ordinary.seed = sample; peril.seed = sample
			var base := CombatRules.roll_damage(profile,ordinary)
			var damage := CombatRules.roll_damage(profile,peril,kind,true)
			assert(damage.posture == base.posture)
			var band := CombatRules.enemy_peril_health(kind)
			if band == Vector2.ZERO: assert(damage == base)
			else: assert(damage.hp >= band.x and damage.hp <= band.y and damage.hp >= 100 and damage.hp <= 250)
			peril.seed = sample
			assert(CombatRules.roll_damage(profile,peril,kind,false) == base, "Player/PvP rolls unchanged")
		assert(profile == before)
	for kind in ["thrust","sweep","spin","grab"]:
		enemy.reset_for_practice(); player.reset_for_practice()
		enemy.position = Vector3(0,.05,0); player.position = Vector3(0,.05,-1.2)
		enemy.visual.rotation.y = 0; player.visual.rotation.y = PI
		await physics_frame
		await physics_frame
		enemy.start_attack(kind)
		enemy.resolve_attack()
		var hp_loss := player.max_hp-player.hp
		assert(hp_loss >= 100 and hp_loss <= 250, "Real enemy contact: "+kind+" "+str(hp_loss))
		var hp := player.hp
		enemy.resolve_attack()
		assert(player.hp == hp, "Contact remains deduplicated")
	# Higher rolled damage still respects both thrust counter paths.
	for counter in ["deflect","mikiri"]:
		enemy.reset_for_practice(); player.reset_for_practice()
		enemy.position = Vector3(0,.05,0); player.position = Vector3(0,.05,-1.2)
		enemy.visual.rotation.y = 0; player.visual.rotation.y = PI
		if counter == "deflect": player.begin_guard()
		else: player.mikiri_left = .2
		var damage := CombatRules.roll_damage(CombatRules.attack_profile("thrust"),enemy.rng,"thrust",true)
		assert(player.receive_attack(damage,"thrust",enemy) == ("DEFLECT" if counter=="deflect" else "MIKIRI"))
		assert(player.hp == player.max_hp)
	# Scripted ring hazards bypass melee resolution but share the same bands.
	enemy.reset_for_practice(); player.reset_for_practice()
	enemy.position = Vector3(0,.05,0); player.position = Vector3(2.5,.05,0)
	var floor_ := StaticBody3D.new(); var collider := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size = Vector3(30,1,30)
	collider.shape = box; floor_.add_child(collider); floor_.position.y = -.5; root.add_child(floor_)
	await physics_frame
	await physics_frame
	var effects := BossMoveEffects.new(); effects.actor = enemy; enemy.add_child(effects)
	effects.set_physics_process(false)
	effects.begin({"effect":"ring","warning":"spin","tell":.6,"count":1})
	effects._physics_process(.61)
	assert(player.max_hp-player.hp >= 140 and player.max_hp-player.hp <= 210)
	assert(player.posture == 75)
	var rules := NetworkManager.compatibility_rules()
	assert(rules.enemy_peril_health == CombatRules.ENEMY_PERIL_HP)
	var old := rules.duplicate(true); old.erase("enemy_peril_health")
	assert(JSON.stringify(old).sha256_text() != NetworkManager.fingerprint())
	print("PASS enemy peril damage: 1500 seeded rolls, player/ordinary/backstab unchanged, posture preserved, actual melee contacts/deduplication, scripted ring, deflect and Mikiri")
	print("COMPATIBILITY_FINGERPRINT ",NetworkManager.fingerprint())
	quit()
