extends RefCounted

const ROLES := {"gate_warden":"warden_orc","storm_heir":"storm","hall_of_echoes":"illusion","marsh_colossus":"colossus","mist_sentinel":"mist","dusk_father":"father","bridge_guardian":"guardian","sky_dragon":"dragon","veil_dancer":"veil","ash_demon":"demon"}

static func apply(actor: Fighter) -> void:
	if NetworkManager.current().cli_server or not bool(GamePreferences.current().data.get("downloaded_boss_models",true)): return
	var boss: String = actor.get_meta("boss_model_role","")
	var role: String = ROLES.get(boss,"")
	if boss == "gate_warden" and GamePreferences.current().data.get("warden_model","orc") == "giant": role = "warden_giant"
	# Black Wolf was removed after the user's device test (5–18 FPS).
	# Reuse the playable first skin for both waves; preserve progression/save IDs.
	if boss == "twin_beasts": role = "wolf_one"
	# Last Oath's explicitly extracted body and the noncommercial weapon remain
	# excluded. Memory of the Father has no approved separate model assignment.
	if role.is_empty(): return
	if actor.base_character.has_node("ImportedBossSkin"): return
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/boss_models/profiles.json"))
	var calibration: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/boss_models/calibration.json"))
	if not profiles.has(role) or not calibration.has(role) or not ResourceLoader.exists(profiles[role].model): push_error("Missing assigned boss model: "+role); return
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
