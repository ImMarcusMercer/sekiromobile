class_name PlayerProgress
extends Node

signal changed

const FLASK_PRICE := 10 # Provisional prototype economy, not final balance.
var save_path := "user://player_profile.json"
var data: Dictionary
var load_error := OK

static func current() -> PlayerProgress:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Progress") as PlayerProgress

func defaults() -> Dictionary:
	return {"version": 2, "cleared_stages": [], "credits": 0, "skill_points": 0, "inventory": {"vitality_flask": 0, "steadfast_charm": 0, "crimson_sugar": 0, "blood_oath_sugar": 0}, "xp": 0, "upgrades": {"vitality": 0, "posture": 0}, "owned_arts": ["whirlwind"], "art_slots": ["whirlwind", "", ""], "item_slots": ["vitality_flask", "steadfast_charm"], "loadouts": {}, "receipts": {}, "owned_characters":["original"],"equipped_character":"original"}

func _ready() -> void:
	load_profile()

func validated(value: Variant) -> Dictionary:
	if not value is Dictionary: return {}
	if value.get("version",0) != 1 and value.get("version",0) != 2: return {}
	if not value.get("cleared_stages") is Array or not value.get("inventory") is Dictionary: return {}
	for key in ["credits", "skill_points"]:
		if not valid_integer(value.get(key)): return {}
	var count: Variant = value.inventory.get("vitality_flask", 0)
	if not valid_integer(count): return {}
	var clean := defaults()
	if int(value.version) == 2:
		var characters: Variant = value.get("owned_characters")
		var equipped: Variant = value.get("equipped_character")
		if not characters is Array or not characters.has("original") or not equipped is String: return {}
		clean.owned_characters = []
		for id in characters:
			if not id is String or not StoreCatalog.CHARACTERS.has(id) or clean.owned_characters.has(id): return {}
			clean.owned_characters.append(id)
		if not clean.owned_characters.has(equipped): return {}
		clean.equipped_character = equipped
	clean.credits = int(value.credits)
	clean.skill_points = int(value.skill_points)
	clean.inventory.vitality_flask = int(count)
	for id in SkillCatalog.ITEMS:
		var stock: Variant = value.inventory.get(id, 0)
		if not valid_integer(stock): return {}
		clean.inventory[id] = int(stock)
	if not valid_integer(value.get("xp", 0)): return {}
	clean.xp = int(value.get("xp", 0))
	var upgrades: Variant = value.get("upgrades", {})
	if not upgrades is Dictionary: return {}
	for stat in clean.upgrades:
		if not valid_integer(upgrades.get(stat, 0)) or upgrades.get(stat, 0) > 10: return {}
		clean.upgrades[stat] = int(upgrades.get(stat, 0))
	var owned: Variant = value.get("owned_arts", ["whirlwind"])
	if not owned is Array: return {}
	clean.owned_arts = []
	for id in owned:
		if not id is String or not SkillCatalog.ARTS.has(id): return {}
		if not clean.owned_arts.has(id): clean.owned_arts.append(id)
	for category in ["art_slots", "item_slots"]:
		var slots: Variant = value.get(category, clean[category])
		if not valid_slots(slots, category == "art_slots", clean.owned_arts): return {}
		clean[category] = slots.duplicate()
	var loadouts: Variant = value.get("loadouts", {})
	if not loadouts is Dictionary or loadouts.size() > 8: return {}
	for title in loadouts:
		var entry: Variant = loadouts[title]
		if not title is String or title.length() > 32 or not entry is Dictionary: return {}
		if not valid_slots(entry.get("arts"), true, clean.owned_arts) or not valid_slots(entry.get("items"), false, clean.owned_arts): return {}
	clean.loadouts = loadouts.duplicate(true)
	var receipts: Variant = value.get("receipts", {})
	if not receipts is Dictionary or receipts.size() > 32: return {}
	for nonce in receipts:
		if not nonce is String: return {}
		var receipt: Variant = receipts[nonce]
		if receipt is Dictionary:
			if not valid_integer(receipt.get("seq")) or not receipt.get("items") is Dictionary: return {}
			for id in receipt.items:
				if not SkillCatalog.ITEMS.has(id) or not valid_integer(receipt.items[id]): return {}
		elif not valid_integer(receipt): return {}
	clean.receipts = receipts.duplicate()
	for id in value.cleared_stages:
		if (not id is float and not id is int) or id != floor(id) or CampaignCatalog.stage(int(id)).is_empty(): return {}
		if not clean.cleared_stages.has(int(id)): clean.cleared_stages.append(int(id))
	clean.cleared_stages.sort()
	# A later stage must not bypass missing earlier clears.
	for i in range(clean.cleared_stages.size()):
		if clean.cleared_stages[i] != i + 1: return {}
	return clean

func valid_integer(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= 0 and value == floor(value)

func valid_slots(slots: Variant, arts: bool, owned: Array) -> bool:
	if not slots is Array or slots.size() != (3 if arts else 2): return false
	var seen := []
	for id in slots:
		if not id is String: return false
		if id == "": continue
		if seen.has(id): return false
		if arts and not owned.has(id): return false
		if not arts and not SkillCatalog.ITEMS.has(id): return false
		seen.append(id)
	return true

func load_profile() -> void:
	data = defaults()
	load_error = OK
	if not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path + ".bak"): return
	for candidate in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var parsed := read_save(candidate)
		if not parsed.is_empty():
			data = parsed
			changed.emit()
			return
	# Do not silently overwrite a corrupt profile with free stock or new rewards.
	load_error = ERR_FILE_CORRUPT

func read_save(path: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK: return {}
	return validated(parser.data)

func commit(next: Dictionary) -> Error:
	if load_error != OK: return load_error
	var clean := validated(next)
	if clean.is_empty(): return ERR_INVALID_DATA
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(clean, "\t"))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK: return error
	if FileAccess.file_exists(save_path):
		# Preserve a known-good previous snapshot. A corrupt primary is not a backup.
		var old := read_save(save_path)
		if not old.is_empty():
			error = DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".bak"))
			if error != OK: return error
	error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(save_path))
	if error == OK:
		data = clean
		changed.emit()
	return error

func stage_unlocked(id: int) -> bool:
	return not CampaignCatalog.stage(id).is_empty() and (id == 1 or data.cleared_stages.has(id - 1))

func next_stage() -> int:
	return mini(CampaignCatalog.STAGES.size(), data.cleared_stages.size() + 1)

func complete_stage(id: int, skill_reward: int, performance := 0.5) -> Dictionary:
	if not stage_unlocked(id): return {"error": ERR_UNAUTHORIZED, "credits": 0, "skill_points": 0}
	if data.cleared_stages.has(id): return {"error": OK, "credits": 0, "skill_points": 0, "first_clear": false}
	var entry := CampaignCatalog.stage(id)
	var next := data.duplicate(true)
	next.cleared_stages.append(id)
	var skills := clampi(skill_reward, 1, 3)
	var score := clampf(performance, 0.0, 1.0) if is_finite(performance) else 0.5
	var awarded_credits := roundi(float(entry.credits) * lerpf(0.8, 1.2, score))
	next.credits += awarded_credits
	next.skill_points += skills
	next.xp += 100 if not entry.boss.is_empty() else 25
	# Deterministic first-clear drop, rarer than guaranteed skill points.
	var dropped := ""
	if posmod(id * 17 + skill_reward * 3, 10) == 0:
		for art in SkillCatalog.ARTS:
			if not next.owned_arts.has(art):
				dropped = art
				next.owned_arts.append(art)
				break
	var error := commit(next)
	return {"error": error, "credits": awarded_credits if error == OK else 0, "skill_points": skills if error == OK else 0, "xp": (100 if not entry.boss.is_empty() else 25) if error == OK else 0, "art": dropped if error == OK else "", "first_clear": error == OK}

func item_count(id: String) -> int:
	return int(data.inventory.get(id, 0))

func purchase_flask() -> Error:
	return purchase_item("vitality_flask")

func purchase_item(id: String, quantity: Variant = 1) -> Error:
	if not SkillCatalog.ITEMS.has(id): return ERR_INVALID_PARAMETER
	if not valid_integer(quantity) or quantity < 1 or quantity > 99: return ERR_INVALID_PARAMETER
	var price: int = SkillCatalog.ITEMS[id].price * int(quantity)
	if data.credits < price: return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.credits -= price
	next.inventory[id] += int(quantity)
	return commit(next)

func owns_character(id: String) -> bool:
	return StoreCatalog.CHARACTERS.has(id) and data.get("owned_characters",["original"]).has(id)

func selected_character() -> String:
	var id: String = data.get("equipped_character","original")
	return id if owns_character(id) else "original"

func purchase_character(id: String, equip_now := true) -> Error:
	if not StoreCatalog.CHARACTERS.has(id): return ERR_INVALID_PARAMETER
	if owns_character(id): return ERR_ALREADY_EXISTS
	var price: int = StoreCatalog.CHARACTERS[id].price
	if data.credits < price: return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.credits -= price
	next.owned_characters.append(id)
	if equip_now: next.equipped_character = id
	return commit(next)

func equip_character(id: String) -> Error:
	if not owns_character(id): return ERR_UNAUTHORIZED
	if selected_character() == id: return OK
	var next := data.duplicate(true)
	next.equipped_character = id
	return commit(next)

func consume_item(id: String) -> Error:
	if not SkillCatalog.ITEMS.has(id) or item_count(id) <= 0: return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.inventory[id] -= 1
	return commit(next)

func consume_confirmed(id: String, nonce: String, sequence: int) -> Error:
	var previous: Variant = data.receipts.get(nonce, 0)
	var last_sequence := int(previous.seq) if previous is Dictionary else int(previous)
	if nonce.is_empty() or sequence <= last_sequence: return ERR_ALREADY_EXISTS
	if not SkillCatalog.ITEMS.has(id) or item_count(id) <= 0: return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.inventory[id] -= 1
	var uses: Dictionary = previous.items.duplicate() if previous is Dictionary else {}
	uses[id] = int(uses.get(id, 0)) + 1
	next.receipts[nonce] = {"seq": sequence, "items": uses}
	while next.receipts.size() > 32: next.receipts.erase(next.receipts.keys()[0])
	return commit(next)

func purchase_art(id: String) -> Error:
	if not SkillCatalog.ARTS.has(id) or data.owned_arts.has(id): return ERR_INVALID_PARAMETER
	var price: int = SkillCatalog.ARTS[id].price
	if data.credits < price: return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.credits -= price
	next.owned_arts.append(id)
	return commit(next)

func equip(arts: bool, slot: int, id: String) -> Error:
	if slot < 0 or slot >= (3 if arts else 2): return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	var key := "art_slots" if arts else "item_slots"
	# Swapping an already-equipped ability moves it instead of duplicating it.
	var previous: int = next[key].find(id) if id != "" else -1
	if previous >= 0: next[key][previous] = next[key][slot]
	next[key][slot] = id
	return commit(next)

func upgrade(stat: String) -> Error:
	if not data.upgrades.has(stat) or data.upgrades[stat] >= 10 or data.skill_points <= 0: return ERR_UNAVAILABLE
	var next := data.duplicate(true)
	next.skill_points -= 1
	next.upgrades[stat] += 1
	return commit(next)

func player_level() -> int:
	return 1 + int(data.xp / 100)

func save_loadout(title: String) -> Error:
	if title.is_empty() or title.length() > 32: return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	next.loadouts[title] = {"arts": data.art_slots.duplicate(), "items": data.item_slots.duplicate()}
	return commit(next)

func use_loadout(title: String) -> Error:
	if not data.loadouts.has(title): return ERR_DOES_NOT_EXIST
	var next := data.duplicate(true)
	next.art_slots = data.loadouts[title].arts.duplicate()
	next.item_slots = data.loadouts[title].items.duplicate()
	return commit(next)
