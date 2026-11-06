class_name GameSession
extends Node

const MENU_SCENE := "res://scenes/MainMenu.tscn"
const ARENA_SCENE := "res://scenes/Main.tscn"
const BOSSES := [
	{"id": "gate_warden", "name": "Gate Warden", "origin": "campaign"},
	{"id": "storm_heir", "name": "Storm Heir", "origin": "campaign"},
	{"id": "hall_of_echoes", "name": "Hall of Echoes", "origin": "campaign"},
	{"id": "marsh_colossus", "name": "Marsh Colossus", "origin": "campaign"},
	{"id": "mist_sentinel", "name": "Mist Sentinel", "origin": "campaign"},
	{"id": "dusk_father", "name": "Dusk Father", "origin": "campaign"},
	{"id": "bridge_guardian", "name": "Bridge Guardian", "origin": "campaign"},
	{"id": "sky_dragon", "name": "Sky Dragon", "origin": "campaign"},
	{"id": "last_oath", "name": "The Last Oath", "origin": "campaign"},
	{"id": "veil_dancer", "name": "Veil Dancer", "origin": "seasonal"},
	{"id": "twin_beasts", "name": "Twin Beasts", "origin": "seasonal"},
	{"id": "father_memory", "name": "Memory of the Father", "origin": "seasonal"},
	{"id": "ash_demon", "name": "Ash Demon", "origin": "seasonal"},
]

var controls_tutorial_shown := false
var mode := "test"
var arena_index := 0
var boss_id := ""
var stage_id := 0
var attempt_skill_reward := 1
const PRACTICE_FLASKS := 2 # Temporary per-attempt allowance; provisional.
var unlocked_bosses: Array[String] = []
var temporary_allowances := {}
var match_used := {}
var activation_sequence := 0
var confirmed_sequence := 0
var attempt_nonce := ""
var art_slots: Array = []
var item_slots: Array = []
var save_path := "user://boss_memories.cfg"
var trial_bosses: Array[String] = []
var trial_index := 0
var trial_carry := {}
var trial_elapsed := 0.0
var trial_deflects := 0

static func current() -> GameSession:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Session") as GameSession

func _ready() -> void:
	load_memories()
	# Repair a memory unlock if a previous profile save completed before its unlock save.
	if save_path == "user://boss_memories.cfg":
		for id in PlayerProgress.current().data.cleared_stages:
			var encounter := CampaignCatalog.stage(id)
			if not str(encounter.get("boss", "")).is_empty(): record_boss_defeat(encounter.boss, "campaign")

func known_boss(id: String) -> bool:
	for boss in BOSSES:
		if boss.id == id: return true
	return false

func load_memories() -> void:
	unlocked_bosses.clear()
	var config := ConfigFile.new()
	if config.load(save_path) != OK: return
	var saved: Variant = config.get_value("memories", "unlocked", [])
	if not saved is Array and not saved is PackedStringArray: return
	for id in saved:
		if id is String and known_boss(id) and not unlocked_bosses.has(id):
			unlocked_bosses.append(id)

func record_boss_defeat(id: String, origin: String) -> Error:
	# Practice/Test/reflection victories cannot unlock bosses or award progression.
	if origin not in ["campaign", "seasonal"] or not known_boss(id): return ERR_INVALID_PARAMETER
	if unlocked_bosses.has(id): return OK
	var config := ConfigFile.new()
	var updated := unlocked_bosses.duplicate()
	updated.append(id)
	config.set_value("memories", "unlocked", updated)
	var error := config.save(save_path)
	if error == OK: unlocked_bosses.append(id)
	return error

func reflection_scene(id: String) -> String:
	return "res://scenes/bosses/" + id + ".tscn" if known_boss(id) else ""

func reflection_available(id: String) -> bool:
	return unlocked_bosses.has(id) and ResourceLoader.exists(reflection_scene(id))

func open_reflection(id: String) -> Error:
	if not reflection_available(id): return ERR_UNAVAILABLE
	mode = "reflection"
	boss_id = id
	stage_id = 0
	var encounter := CampaignCatalog.boss(id)
	if not encounter.is_empty(): arena_index = encounter.arena
	temporary_allowances.clear()
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(reflection_scene(id))

func start_duel(arena: int, development_test := false) -> Error:
	mode = "test" if development_test else "single_player"
	arena_index = clampi(arena, 0, 4)
	boss_id = ""
	stage_id = 0
	temporary_allowances.clear()
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(ARENA_SCENE)

func open_menu() -> Error:
	get_tree().paused = false
	trial_carry.clear()
	CombatAudio.stop_effects()
	mode = "menu"
	temporary_allowances.clear()
	boss_id = ""
	stage_id = 0
	return get_tree().change_scene_to_file(MENU_SCENE)

func is_pvp_mode() -> bool:
	return mode in ["pvp", "practice", "practice_pvp", "classic", "ranked", "private_room"]

func permits_rewards() -> bool:
	return mode in ["campaign", "seasonal", "ranked"]

func uses_persistent_inventory() -> bool:
	return mode in ["campaign", "single_player", "ranked"]

func start_campaign_stage(id: int) -> Error:
	if not PlayerProgress.current().stage_unlocked(id): return ERR_UNAUTHORIZED
	var entry := CampaignCatalog.stage(id)
	mode = "campaign"
	stage_id = id
	arena_index = entry.arena
	boss_id = entry.boss
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(ARENA_SCENE)

func prepare_attempt() -> void:
	if mode == "gauntlet" and trial_index > 0: return
	temporary_allowances.clear()
	match_used.clear()
	activation_sequence = 0
	confirmed_sequence = 0
	attempt_nonce = Crypto.new().generate_random_bytes(16).hex_encode()
	for id in SkillCatalog.ITEMS:
		match_used[id] = 0
		if not uses_persistent_inventory(): temporary_allowances[id] = PRACTICE_FLASKS
	art_slots = PlayerProgress.current().data.art_slots.duplicate()
	item_slots = PlayerProgress.current().data.item_slots.duplicate()
	if mode == "tutorial":
		art_slots = ["whirlwind", "piercing_gale", "iron_descent"]
		item_slots = ["vitality_flask", "steadfast_charm"]
	if mode == "test":
		for slot in range(3):
			if art_slots[slot] != "": continue
			for id in SkillCatalog.ARTS:
				if not art_slots.has(id):
					art_slots[slot] = id
					break
	attempt_skill_reward = randi_range(1, 3)

func available_item(id: String) -> int:
	var stock := PlayerProgress.current().item_count(id) if uses_persistent_inventory() else int(temporary_allowances.get(id, 0))
	return mini(stock, maxi(0, SkillCatalog.RANKED_CAP - int(match_used.get(id, 0)))) if mode == "ranked" else stock

func activate_item(id: String) -> Error:
	activation_sequence += 1
	return confirm_item(id, attempt_nonce, activation_sequence)

func confirm_item(id: String, nonce: String, sequence: int) -> Error:
	if nonce != attempt_nonce or sequence <= confirmed_sequence: return ERR_ALREADY_EXISTS
	if not SkillCatalog.ITEMS.has(id): return ERR_INVALID_PARAMETER
	if available_item(id) <= 0: return ERR_UNAVAILABLE
	if uses_persistent_inventory():
		var error := PlayerProgress.current().consume_confirmed(id, nonce, sequence)
		if error != OK: return error
	else: temporary_allowances[id] -= 1
	confirmed_sequence = sequence
	activation_sequence = maxi(activation_sequence, sequence)
	match_used[id] = int(match_used.get(id, 0)) + 1
	return OK

func start_tutorial() -> Error:
	mode = "tutorial"
	stage_id = 0
	boss_id = ""
	arena_index = 2
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(ARENA_SCENE)

func start_gauntlet(ids: Array) -> Error:
	if ids.size() < 2 or ids.size() > 9: return ERR_INVALID_PARAMETER
	var checked: Array[String] = []
	for id in ids:
		if not id is String or checked.has(id) or not reflection_available(id): return ERR_UNAUTHORIZED
		checked.append(id)
	trial_bosses = checked
	trial_index = 0
	trial_elapsed = 0
	trial_deflects = 0
	trial_carry.clear()
	mode = "gauntlet"
	stage_id = 0
	return enter_trial_round()

func enter_trial_round() -> Error:
	boss_id = trial_bosses[trial_index]
	arena_index = CampaignCatalog.boss(boss_id).arena
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(reflection_scene(boss_id))

func next_trial_round(carry: Dictionary, seconds: float, deflects: int) -> Error:
	if mode != "gauntlet" or trial_index + 1 >= trial_bosses.size(): return ERR_UNAVAILABLE
	trial_carry = carry.duplicate(true)
	trial_elapsed += seconds
	trial_deflects += deflects
	trial_index += 1
	return enter_trial_round()

func retry_attempt() -> Error:
	get_tree().paused = false
	if mode == "gauntlet": return start_gauntlet(trial_bosses.duplicate())
	return get_tree().reload_current_scene()

func record_campaign_win() -> Dictionary:
	if mode != "campaign": return {"error": ERR_UNAUTHORIZED}
	var result := PlayerProgress.current().complete_stage(stage_id, attempt_skill_reward)
	if result.error == OK and not boss_id.is_empty():
		result["memory_error"] = record_boss_defeat(boss_id, "campaign")
	return result

# Trusted local snapshot only. Online reconnect must obtain this from its server,
# never accept a client's supplied allowances, mode or loadout as authority.
func attempt_snapshot() -> Dictionary:
	return {"mode": mode, "nonce": attempt_nonce, "used": match_used.duplicate(), "temporary": temporary_allowances.duplicate(), "sequence": confirmed_sequence, "arts": art_slots.duplicate(), "items": item_slots.duplicate()}

func restore_attempt(snapshot: Dictionary) -> Error:
	if snapshot.get("mode") != mode or snapshot.get("nonce") != attempt_nonce: return ERR_UNAUTHORIZED
	if not snapshot.get("sequence") is int or snapshot.sequence < 0: return ERR_INVALID_DATA
	if not snapshot.get("used") is Dictionary: return ERR_INVALID_DATA
	# Do not roll temporary uses backward within a live attempt.
	for id in SkillCatalog.ITEMS:
		if not snapshot.used.get(id, 0) is int or snapshot.used.get(id, 0) < 0: return ERR_INVALID_DATA
	var used: Dictionary = snapshot.used.duplicate()
	var sequence: int = maxi(confirmed_sequence, snapshot.sequence)
	var receipt: Variant = PlayerProgress.current().data.receipts.get(attempt_nonce, {})
	if uses_persistent_inventory() and receipt is Dictionary and not receipt.is_empty():
		sequence = maxi(sequence, int(receipt.seq))
		for id in receipt.items: used[id] = maxi(int(used.get(id, 0)), int(receipt.items[id]))
	for id in SkillCatalog.ITEMS:
		used[id] = maxi(int(match_used.get(id, 0)), int(used.get(id, 0)))
		if not uses_persistent_inventory(): temporary_allowances[id] = maxi(0, PRACTICE_FLASKS - int(used[id]))
	match_used = used
	confirmed_sequence = sequence
	activation_sequence = maxi(activation_sequence, sequence)
	return OK
