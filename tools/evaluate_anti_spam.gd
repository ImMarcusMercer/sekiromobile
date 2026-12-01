extends SceneTree

const Pilot = preload("res://tests/combat_behavior_pilot.gd")
var player: Fighter
var enemy: Fighter
var metrics := {}
var outcomes := {}
var phase := "before"
var trials := 20
var duration := 55.0
var scope := "representative"
var rows := []
var journal_rows := []
var resume := false
var completed := {}
var counter_serials := {}
var seed_start := 0
var resume_from := ""
var boss_filter := ""
var policies := ["spam","guard","dodge","random","deflect","balanced","expert"]

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("phase="): phase = arg.trim_prefix("phase=")
		if arg.begins_with("seeds="): trials = int(arg.trim_prefix("seeds="))
		if arg.begins_with("duration="): duration = float(arg.trim_prefix("duration="))
		if arg.begins_with("scope="): scope = arg.trim_prefix("scope=")
		if arg=="resume=1": resume = true
		if arg.begins_with("seed_start="): seed_start = int(arg.trim_prefix("seed_start="))
		if arg.begins_with("resume_from="): resume_from = arg.trim_prefix("resume_from="); resume = true
		if arg.begins_with("boss="): boss_filter = arg.trim_prefix("boss=")
		if arg.begins_with("policies="): policies = Array(arg.trim_prefix("policies=").split(","))
	run.call_deferred()

func record_attack(_actor: Fighter,kind: String) -> void:
	outcomes[kind] = int(outcomes.get(kind,0))+1
	if enemy.journal.elapsed-float(enemy.get_meta("last_successful_deflect_at",-100.0))<.9:
		metrics.counter_attempts += 1
		counter_serials[enemy.attack_serial] = true

func result_for(side: String,result: String) -> void:
	var key := side+"_"+result
	metrics[key] = int(metrics.get(key,0))+1
	if side=="enemy" and counter_serials.has(enemy.attack_serial):
		metrics.counter_outcomes[result] = int(metrics.counter_outcomes.get(result,0))+1

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("anti_spam_"+phase)
	GameSession.current().mode = "test"; root.get_node("CombatSound").effects_enabled = false
	Engine.max_fps = 0 # Evaluation throughput, not a gameplay graphics setting.
	Engine.set_meta("combat_evaluation",true)
	GamePreferences.current().data.downloaded_boss_models = false
	GamePreferences.current().data.advanced_enemy_ai = true
	var floor_ := StaticBody3D.new(); var collider := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(120,1,120); collider.shape = box; floor_.add_child(collider); floor_.position.y = -.5; root.add_child(floor_)
	player = Fighter.new(); player.is_player = true; enemy = Fighter.new()
	player.combatant_state = CombatantState.private_practice("evaluation",1,["","",""],["vitality_flask",""])
	root.add_child(player); root.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	for actor in [player,enemy]:
		actor.set_physics_process(false); actor.base_character.process_mode = Node.PROCESS_MODE_DISABLED
		actor.base_character.pose_driver.active = false
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.damage_received.connect(func(amount): metrics.received += amount)
	enemy.damage_received.connect(func(amount): metrics.dealt += amount)
	player.struck.connect(func(_victim,result): result_for("player",result))
	enemy.struck.connect(func(_victim,result): result_for("enemy",result))
	enemy.attack_started.connect(record_attack)
	var encounters: Array = [CampaignCatalog.stage(1),CampaignCatalog.boss("dusk_father"),CampaignCatalog.boss("last_oath"),CampaignCatalog.boss("marsh_colossus")]
	if scope=="all":
		encounters.clear()
		for id in range(1,55): encounters.append(CampaignCatalog.stage(id))
		for id in ["veil_dancer","twin_beasts","father_memory","ash_demon"]: encounters.append(CampaignCatalog.boss(id))
	if boss_filter!="": encounters = encounters.filter(func(entry):return entry.boss==boss_filter)
	await physics_frame
	if resume:
		var path := "res://docs/anti_spam_evidence/"+(resume_from if resume_from!="" else phase)+"-"+scope
		if FileAccess.file_exists(path+".json"):
			rows = JSON.parse_string(FileAccess.get_file_as_string(path+".json")).rows
			journal_rows = JSON.parse_string(FileAccess.get_file_as_string(path+"-journals.json"))
			rows = rows.filter(func(row):return int(row.seed)>=seed_start and int(row.seed)<seed_start+trials)
			if seed_start!=0: journal_rows = []
			for row in rows: completed[str(int(row.encounter))+":"+str(row.behavior)+":"+str(int(row.seed))] = true
	for entry in encounters:
		enemy.ai_style = str(entry.style)
		# Restore the actual weapon/timeline adapters once per style.
		if enemy.weapon_controller != null: enemy.weapon_controller.cancel(); enemy.weapon_controller = null
		if enemy.has_node("OathEquipment"): enemy.get_node("OathEquipment").queue_free(); await process_frame
		if enemy.ai_style=="oath": EnemyAppearance.configure(enemy,"oath")
		if str(entry.boss)!="": enemy.set_meta("boss_model_role",entry.boss)
		elif enemy.has_meta("boss_model_role"): enemy.remove_meta("boss_model_role")
		if entry.boss=="twin_beasts": enemy.set_meta("named_move_style","twins")
		elif enemy.has_meta("named_move_style"): enemy.remove_meta("named_move_style")
		for behavior in policies:
			for seed_ in range(seed_start,seed_start+trials):
				if completed.has(str(int(entry.id))+":"+behavior+":"+str(seed_)): continue
				metrics = {"received":0.0,"dealt":0.0,"player_posture":0.0,"enemy_posture":0.0,"hit_stun":0.0,"opportunities":0,"interruptions":0,"breaks":0,"counters":0,"counter_attempts":0,"counter_outcomes":{}}; outcomes = {}; counter_serials = {}
				for actor in [player,enemy]:
					actor.reset_for_practice(); actor.journal = CombatJournal.new(); actor.rng.seed = 5100+seed_
					actor.ai_planned_attack = ""
					if actor.weapon_controller!=null:
						actor.weapon_controller.next_bow = 0
						actor.weapon_controller.previous_id = ""
						actor.weapon_controller.select_weapon("hammer" if actor.ai_style in ["colossus","warden","sentinel"] else ("spear" if actor.ai_style in ["guardian","hunter"] else "sword"))
					if actor.has_node("OathEquipment"):
						actor.get_node("OathEquipment").transition_elapsed = -1
						actor.get_node("OathEquipment").set_electric(false)
						actor.get_node("OathEquipment").select_weapon("sword")
					for key in ["last_successful_block_at","last_successful_deflect_at","last_deflected_at","last_named_move"]:
						if actor.has_meta(key): actor.remove_meta(key)
				player.combatant_state = CombatantState.private_practice("evaluation",1,["","",""],["vitality_flask",""])
				player.position = Vector3(0,.01,1.1); enemy.position = Vector3(0,.01,-1.1)
				player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
				player.move_and_slide(); enemy.move_and_slide()
				var pilot := Pilot.new(); pilot.actor = player; pilot.behavior = behavior; pilot.rng.seed = 7100+seed_
				var elapsed := 0.0; var last_event := 0
				for tick in range(int(duration*60)):
					# Batch fixed 60 Hz simulation steps; engine physics delta stays
					# 1/60 for CharacterBody movement. No device timing claim.
					if tick%120==0: await physics_frame
					pilot.tick(1.0/60)
					player.anim_player.advance(1.0/60); enemy.anim_player.advance(1.0/60)
					var active := enemy.attack_left>0; var old_hearts := enemy.hearts; var old_damage: float = metrics.dealt
					player.simulate_step(1.0/60); enemy.simulate_step(1.0/60)
					if active and enemy.attack_left<=0 and enemy.hearts==old_hearts and metrics.dealt>old_damage: metrics.interruptions += 1
					# Gameplay projectiles must advance on the same 60 Hz clock as
					# Fighter, independently of the batched presentation frames.
					if is_instance_valid(enemy.move_sequence.effects):
						enemy.move_sequence.effects.set_physics_process(false)
						enemy.move_sequence.effects._physics_process(1.0/60)
					metrics.player_posture = maxf(metrics.player_posture,player.posture); metrics.enemy_posture = maxf(metrics.enemy_posture,enemy.posture)
					if enemy.reaction_left>0: metrics.hit_stun += 1.0/60
					if enemy.journal.can_act(enemy): metrics.opportunities += 1
					for index in range(enemy.journal.events.size()-1,-1,-1):
						var event: Dictionary = enemy.journal.events[index]
						if event.seq<=last_event: break
						if event.action=="posture_break": metrics.breaks += 1
						if event.action=="initiative_counter": metrics.counters += 1
					last_event = enemy.journal.sequence
					elapsed += 1.0/60
					if enemy.hearts<=0 or player.hearts<=0: break
				var row := {"encounter":entry.id,"boss":entry.boss,"style":entry.style,"behavior":behavior,"seed":seed_,"win":enemy.hearts<=0,"lost":player.hearts<=0,"seconds":elapsed,"player_hearts":player.hearts,"enemy_hearts":enemy.hearts,"metrics":metrics.duplicate(),"attacks":outcomes.duplicate()}
				rows.append(row)
				if seed_==0 and behavior in ["spam","balanced"]: journal_rows.append({"encounter":entry.id,"behavior":behavior,"player":player.journal.events.duplicate(true),"enemy":enemy.journal.events.duplicate(true)})
			print("EVAL ",phase," ",entry.id," ",behavior," seeds ",trials)
			write_results()
	write_results()
	print("PASS evaluation completed ",rows.size()," trials; phase=",phase)
	quit()

func write_results() -> void:
	var path := "res://docs/anti_spam_evidence/"+phase+"-"+scope
	FileAccess.open(path+".json",FileAccess.WRITE).store_string(JSON.stringify({"phase":phase,"scope":scope,"seeds":trials,"duration":duration,"physics_hz":60,"arena":"flat isolated duel; no objective hazards or adds","player_stats":{"hp":1000,"posture":800,"hearts":3,"upgrades":0},"rows":rows},"\t"))
	FileAccess.open(path+"-journals.json",FileAccess.WRITE).store_string(JSON.stringify(journal_rows,"\t"))
