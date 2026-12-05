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

var challenge_modifier := "standard"
var practice_attack := ""
var checkpoint_path := "user://offline_checkpoint.dat"
var checkpoint := {}
var pending_resume := {}
var restoring_checkpoint := false
var controls_tutorial_shown := false
var menu_destination := ""
var mode := "test"
var base_character_choice := "original"
var dev_boss_test := false
var dev_art_candidates := false # Editor review only; never persisted or enabled by exports.
var sandbox_config := {"player":"original","opponent":"dummy","behavior":"idle","arena":2,"unlimited":true,"invulnerable":true,"arts":["one_mind","spear_pierce","hammer_crash"],"items":["vitality_flask","steadfast_charm"]}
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
	sync_base_character()
	GamePreferences.current().changed.connect(sync_base_character)
	PlayerProgress.current().changed.connect(sync_base_character)
	load_memories()
	# Repair a memory unlock if a previous profile save completed before its unlock save.
	if save_path == "user://boss_memories.cfg":
		for id in PlayerProgress.current().data.cleared_stages:
			var encounter := CampaignCatalog.stage(id)
			if not str(encounter.get("boss", "")).is_empty(): record_boss_defeat(encounter.boss, "campaign")

func sync_base_character() -> void:
	# Ownership and equipment share the profile's atomic transaction. Old free
	# preferences cannot unlock Samurai or override the original starter.
	base_character_choice = PlayerProgress.current().selected_character()
	if OS.is_debug_build():
		if "--samurai-once" in OS.get_cmdline_user_args(): base_character_choice = "samurai"
		if "--original-once" in OS.get_cmdline_user_args(): base_character_choice = "original"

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

static func dev_mode_available() -> bool:
	# Normal exports stay closed. A separately named debug-only phone-test
	# flavor exposes direct boss selection without altering campaign saves.
	return OS.is_debug_build() and (OS.has_feature("editor") or OS.has_feature("boss_asset_testing"))

func open_dev_boss(id: String) -> Error:
	if not dev_mode_available(): return ERR_UNAUTHORIZED
	if not known_boss(id) or not ResourceLoader.exists(reflection_scene(id)): return ERR_UNAVAILABLE
	dev_boss_test = true
	mode = "reflection"
	boss_id = id
	stage_id = 0
	practice_attack = ""
	pending_resume.clear()
	trial_carry.clear()
	var encounter := CampaignCatalog.boss(id)
	if not encounter.is_empty(): arena_index = encounter.arena
	temporary_allowances.clear()
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(reflection_scene(id))

func open_reflection(id: String) -> Error:
	if not reflection_available(id): return ERR_UNAVAILABLE
	dev_boss_test = false
	mode = "reflection"
	boss_id = id
	stage_id = 0
	var encounter := CampaignCatalog.boss(id)
	if not encounter.is_empty(): arena_index = encounter.arena
	temporary_allowances.clear()
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(reflection_scene(id))

func start_duel(arena: int, development_test := false) -> Error:
	practice_attack = ""
	mode = "test" if development_test else "single_player"
	arena_index = clampi(arena, 0, 4)
	boss_id = ""
	stage_id = 0
	temporary_allowances.clear()
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(ARENA_SCENE)

func start_sandbox() -> Error:
	if not dev_mode_available(): return ERR_UNAUTHORIZED
	mode = "sandbox"
	dev_boss_test = false
	boss_id = ""
	stage_id = 0
	practice_attack = ""
	pending_resume.clear()
	trial_carry.clear()
	arena_index = clampi(int(sandbox_config.arena),0,4)
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file("res://scenes/FreeTraining.tscn")

func open_menu() -> Error:
	dev_boss_test = false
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
	if not pending_resume.is_empty():
		var attempt: Dictionary = pending_resume.attempt
		attempt_nonce = attempt.nonce
		match_used = attempt.used.duplicate()
		temporary_allowances = attempt.temporary.duplicate()
		confirmed_sequence = attempt.sequence
		activation_sequence = confirmed_sequence
		art_slots = attempt.arts.duplicate()
		item_slots = attempt.items.duplicate()
		restore_attempt(attempt)
		return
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
	if mode == "sandbox":
		art_slots = sandbox_config.arts.duplicate()
		item_slots = sandbox_config.items.duplicate()
		for id in temporary_allowances: temporary_allowances[id] = 99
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
	if not checkpoint.is_empty() and checkpoint.attempt.nonce == attempt_nonce:
		checkpoint.attempt = attempt_snapshot()
		if write_checkpoint() != OK: clear_checkpoint()
	return OK

func start_tutorial() -> Error:
	mode = "tutorial"
	stage_id = 0
	boss_id = ""
	arena_index = 2
	CombatAudio.stop_effects()
	return get_tree().change_scene_to_file(ARENA_SCENE)

static func demo_mode_available() -> bool:
	return dev_mode_available()

func start_demo(selection := "both") -> Error:
	if not demo_mode_available(): return ERR_UNAUTHORIZED
	if selection not in ["both","dusk_father","last_oath"]: return ERR_INVALID_PARAMETER
	get_tree().paused = false
	trial_bosses.clear()
	if selection == "both": trial_bosses.assign(["dusk_father","last_oath"])
	else: trial_bosses.append(selection)
	trial_index = 0; trial_carry.clear(); temporary_allowances.clear(); pending_resume.clear()
	dev_boss_test = false; practice_attack = ""; mode = "demo"; stage_id = 0
	challenge_modifier = "standard"
	return enter_trial_round()

func next_demo_round() -> Error:
	if mode != "demo" or trial_index+1 >= trial_bosses.size(): return ERR_UNAVAILABLE
	trial_index += 1; trial_carry.clear(); temporary_allowances.clear()
	return enter_trial_round()

func start_gauntlet(ids: Array) -> Error:
	if ids.size() < 2 or ids.size() > 13: return ERR_INVALID_PARAMETER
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

func record_campaign_win(performance := 0.5) -> Dictionary:
	if mode != "campaign": return {"error": ERR_UNAUTHORIZED}
	var result := PlayerProgress.current().complete_stage(stage_id, attempt_skill_reward, performance)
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

func write_checkpoint() -> Error:
	var file := FileAccess.open(checkpoint_path + ".tmp", FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_var(checkpoint, false)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK: return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(checkpoint_path + ".tmp"), ProjectSettings.globalize_path(checkpoint_path))

func save_checkpoint(scene: Node) -> Error:
	if get_tree().current_scene != scene: return OK
	if PlayerProgress.current().save_path != "user://player_profile.json" and checkpoint_path == "user://offline_checkpoint.dat": return OK
	if restoring_checkpoint or mode not in ["campaign", "gauntlet"]: return OK
	checkpoint = {"version": 1, "mode": mode, "stage": stage_id, "boss": boss_id, "wave": scene.wave_index,
		"stats": {"time": scene.fight_seconds, "damage": scene.damage_taken, "counters": scene.successful_counters, "deflects": scene.perfect_deflects},
		"carry": scene.capture_carry(), "attempt": attempt_snapshot(), "trial": trial_bosses.duplicate(),
		"trial_index": trial_index, "elapsed": trial_elapsed, "deflects": trial_deflects, "skill_reward": attempt_skill_reward}
	return write_checkpoint()

func read_checkpoint() -> Dictionary:
	if not FileAccess.file_exists(checkpoint_path): return {}
	var file := FileAccess.open(checkpoint_path, FileAccess.READ)
	if file == null: return {}
	var value: Variant = file.get_var(false)
	if not value is Dictionary or value.get("version") != 1 or value.get("mode") not in ["campaign", "gauntlet"]: return {}
	for key in ["carry", "attempt", "stats"]:
		if not value.get(key) is Dictionary: return {}
	for key in ["time", "damage", "counters", "deflects"]:
		var number: Variant = value.stats.get(key)
		if not (number is float or number is int) or not is_finite(float(number)) or number < 0: return {}
	for key in ["hp", "posture", "hearts", "focus", "buff_left", "item_cooldown"]:
		var number: Variant = value.carry.get(key)
		if not (number is float or number is int) or not is_finite(float(number)) or number < 0: return {}
	if value.carry.hearts < 1 or value.carry.hearts > 3: return {}
	if not value.carry.get("buff_id") is String or not value.carry.get("cooldowns") is Dictionary: return {}
	for cooldown in value.carry.cooldowns.values():
		if not (cooldown is float or cooldown is int) or not is_finite(float(cooldown)) or cooldown < 0: return {}
	for key in ["stage", "wave", "trial_index", "deflects", "skill_reward"]:
		if not value.get(key) is int or value[key] < 0: return {}
	if not value.get("trial") is Array or not value.get("elapsed") is float or not value.get("boss") is String: return {}
	for key in ["used", "temporary"]:
		if not value.attempt.get(key) is Dictionary: return {}
		for count in value.attempt[key].values():
			if not count is int or count < 0: return {}
	if not value.attempt.get("nonce") is String or not value.attempt.get("sequence") is int or value.attempt.sequence < 0: return {}
	if value.attempt.get("mode") != value.mode: return {}
	if not PlayerProgress.current().valid_slots(value.attempt.get("arts"), true, PlayerProgress.current().data.owned_arts): return {}
	if not PlayerProgress.current().valid_slots(value.attempt.get("items"), false, []): return {}
	if value.mode == "campaign":
		if not PlayerProgress.current().stage_unlocked(value.stage): return {}
		var entry := CampaignCatalog.stage(value.stage)
		if value.wave >= maxi(1, entry.get("waves", []).size()) or value.boss != entry.boss: return {}
	elif value.trial_index >= value.trial.size() or value.trial.size() < 2 or value.boss != value.trial[value.trial_index]: return {}
	else:
		for id in value.trial:
			if not id is String or not reflection_available(id): return {}
	return value

func resume_checkpoint() -> Error:
	var saved := read_checkpoint()
	if saved.is_empty(): return ERR_FILE_CORRUPT
	pending_resume = saved.duplicate(true)
	checkpoint = saved.duplicate(true)
	mode = saved.mode
	stage_id = saved.stage
	boss_id = saved.boss
	trial_bosses.assign(saved.trial)
	trial_index = saved.trial_index
	trial_elapsed = saved.elapsed
	trial_deflects = saved.deflects
	attempt_skill_reward = saved.skill_reward
	return get_tree().change_scene_to_file(ARENA_SCENE)

func clear_checkpoint() -> void:
	if not checkpoint.is_empty() and checkpoint.attempt.nonce != attempt_nonce: return
	if PlayerProgress.current().save_path != "user://player_profile.json" and checkpoint_path == "user://offline_checkpoint.dat": return
	checkpoint.clear()
	pending_resume.clear()
	if FileAccess.file_exists(checkpoint_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(checkpoint_path))

func restore_checkpoint_scene(scene: Node) -> void:
	if pending_resume.is_empty():
		if save_checkpoint(scene) != OK: scene._on_item_feedback("Checkpoint could not be saved.")
		return
	restoring_checkpoint = true
	var saved := pending_resume.duplicate(true)
	pending_resume.clear()
	for i in range(saved.wave): scene.advance_wave()
	scene.restore_carry(saved.carry)
	scene.fight_seconds = saved.stats.time
	scene.damage_taken = saved.stats.damage
	scene.successful_counters = int(saved.stats.counters)
	scene.perfect_deflects = int(saved.stats.deflects)
	restoring_checkpoint = false

func start_move_practice(kind: String) -> Error:
	if kind not in ["light", "cross_cut", "double_cut", "overhead_cut", "thrust", "sweep", "grab", "spin"]: return ERR_INVALID_PARAMETER
	var error := start_duel(2, true)
	if error == OK: practice_attack = kind
	return error

func start_optional(id: String) -> Error:
	if not CampaignCatalog.OPTIONAL.has(id) or not PlayerProgress.current().data.cleared_stages.has(6): return ERR_UNAUTHORIZED
	mode = "challenge"
	stage_id = 0
	boss_id = id
	practice_attack = ""
	return get_tree().change_scene_to_file(reflection_scene(id))

func record_key(base: String) -> String:
	return base if challenge_modifier == "standard" else base + ":" + challenge_modifier
