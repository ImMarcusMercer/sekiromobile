class_name SandboxCatalog
extends RefCounted

static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = [
		{"id":"original","name":"Original Shinobi","style":"balanced","model":"original"},
		{"id":"samurai","name":"Samurai","style":"balanced","model":"samurai"},
		{"id":"dummy","name":"Training Swordsman","style":"training","model":"original"}]
	var roles: Dictionary = preload("res://scripts/boss_models/registry.gd").ROLES
	for boss in GameSession.BOSSES:
		var data := CampaignCatalog.boss(boss.id)
		result.append({"id":boss.id,"name":boss.name,"style":data.style,"role":"wolf_one" if boss.id == "twin_beasts" else roles.get(boss.id,""),"boss":boss.id,"model":"original"})
	result.append({"id":"warden_giant","name":"Gate Warden / Giant model","style":"warden","role":"warden_giant","model":"original"})
	var seen := {}
	for stage in CampaignCatalog.STAGES:
		if not str(stage.get("boss","")).is_empty() or seen.has(stage.style): continue
		seen[stage.style] = true
		result.append({"id":"enemy_"+str(stage.style),"name":str(stage.enemy)+" / enemy","style":stage.style,"model":"original"})
	return result

static func entry(id: String) -> Dictionary:
	for item in entries():
		if item.id == id: return item
	return entries()[0]

static func create(id: String, controlled: bool, parent: Node) -> Fighter:
	var data := entry(id)
	var actor := Fighter.new()
	actor.is_player = controlled
	actor.use_profile_character = false
	actor.base_character_model = data.model
	actor.ai_style = data.style
	if data.style in ["shinobi","illusion"]: actor.character_variant = "female"
	parent.add_child(actor)
	if id not in ["original","samurai","dummy"]:
		# Configure the existing outfit and native move libraries, then select
		# the exact approved skin independent of the user's graphics preference.
		EnemyAppearance.configure(actor,data.style)
		var role := str(data.get("role",""))
		if not role.is_empty():
			var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/boss_models/profiles.json"))
			var calibration: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/boss_models/calibration.json"))
			var kind: String = profiles[role].kind
			var adapter: Node
			if kind == "bridge": adapter = load("res://scripts/boss_models/bridge_skin.gd").new()
			elif kind in ["quadruped","dragon"]: adapter = load("res://scripts/boss_models/creature_skin.gd").new()
			else: adapter = load("res://scripts/boss_models/humanoid_skin.gd").new()
			adapter.name = "ImportedBossSkin"
			actor.base_character.add_child(adapter)
			if kind == "bridge": adapter.setup(actor)
			elif kind == "humanoid": adapter.initialize_skin(actor,profiles[role],calibration[role],role)
			else: adapter.setup(actor,profiles[role],calibration[role],role)
			actor.set_meta("imported_model_role",role)
		if data.get("boss","") == "twin_beasts": actor.set_meta("named_move_style","twins")
	actor.set_meta("sandbox_style",data.style)
	return actor
