class_name CombatantState
extends RefCounted

# Authority-owned private-practice state. Never reads or writes PlayerProgress.
# Construct a fresh instance per participant and per match; not from client snapshots.
const TEMPORARY_STOCK := 2
var art_slots: Array = []
var item_slots: Array = []
var temporary_allowances: Dictionary = {}
var match_used: Dictionary = {}
var attempt_nonce := ""
var activation_sequence := 0
var confirmed_sequence := 0

static func private_practice(match_id: String, entity_id: int, arts: Array, items: Array) -> CombatantState:
	if match_id.is_empty() or entity_id < 0: return null
	if arts.size() != SkillCatalog.ART_SLOTS or items.size() != SkillCatalog.ITEM_SLOTS: return null
	for id in arts:
		if not id is String or (id != "" and not SkillCatalog.ARTS.has(id)): return null
	for id in items:
		if not id is String or (id != "" and not SkillCatalog.ITEMS.has(id)): return null
	var result := CombatantState.new()
	result.attempt_nonce = "%s:%d" % [match_id, entity_id]
	result.art_slots = arts.duplicate()
	result.item_slots = items.duplicate()
	for id in SkillCatalog.ITEMS:
		result.temporary_allowances[id] = TEMPORARY_STOCK
		result.match_used[id] = 0
	return result

func available_item(id: String) -> int:
	return int(temporary_allowances.get(id, 0)) if item_slots.has(id) else 0

func activate_item(id: String) -> Error:
	activation_sequence += 1
	return confirm_item(id, attempt_nonce, activation_sequence)

func confirm_item(id: String, nonce: String, sequence: int) -> Error:
	if nonce != attempt_nonce or sequence <= confirmed_sequence: return ERR_ALREADY_EXISTS
	if not SkillCatalog.ITEMS.has(id) or not item_slots.has(id): return ERR_INVALID_PARAMETER
	if available_item(id) <= 0: return ERR_UNAVAILABLE
	temporary_allowances[id] -= 1
	match_used[id] += 1
	confirmed_sequence = sequence
	activation_sequence = maxi(activation_sequence, sequence)
	return OK

func allows_art(id: String) -> bool:
	return SkillCatalog.ARTS.has(id) and art_slots.has(id)
