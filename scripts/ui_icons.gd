class_name UIIcons
extends RefCounted

static var cache := {}

static func get_icon(id: String) -> Texture2D:
	if id == "heal": id = "vitality_flask"
	var key: String = {"vitality_flask": "flask", "steadfast_charm": "charm", "crimson_sugar": "crimson", "blood_oath_sugar": "oath", "piercing_gale": "gale", "iron_descent": "descent", "flowing_edge": "flow", "ash_reversal": "shield", "light": "sword", "guard": "shield"}.get(id, id)
	var path := "res://assets/ui/icons/" + key + ".svg"
	if not ResourceLoader.exists(path): key = "sword"
	if not cache.has(key): cache[key] = load("res://assets/ui/icons/" + key + ".svg")
	return cache[key]

static func for_label(label: String) -> Texture2D:
	var text := label.to_lower()
	for id in SkillCatalog.ITEMS:
		if text.contains(str(SkillCatalog.ITEMS[id].name).to_lower()): return get_icon(id)
	for id in SkillCatalog.ARTS:
		if text.contains(str(SkillCatalog.ARTS[id].name).to_lower()): return get_icon(id)
	for pair in [["controls", "controls"], ["mapping", "mapping"], ["resume", "play"], ["restart", "memory"], ["main menu", "back"], ["camera", "camera"], ["sound", "sound"], ["back", "back"], ["quit", "exit"], ["option", "settings"], ["supplies", "bag"], ["equipment", "bag"], ["ranked", "rank"], ["records", "rank"], ["trial", "rank"], ["reflection", "memory"], ["multiplayer", "duel"], ["pvp", "duel"], ["classic", "duel"], ["campaign", "campaign"], ["continue", "play"], ["save", "save"], ["use ", "play"], ["train", "shield"], ["rooftop", "arena"], ["field", "arena"], ["court", "arena"], ["bridge", "arena"], ["monastery", "arena"]]:
		if text.contains(pair[0]): return get_icon(pair[1])
	return get_icon("sword")
