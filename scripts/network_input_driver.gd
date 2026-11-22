class_name NetworkInputDriver
extends RefCounted

# Preserve short taps and discrete actions while a frame awaits acknowledgment.
const MAX_EDGES := 24
var sequence := 0
var pending: Dictionary = {}
var edges: Array[Dictionary] = []
var attack := false
var guard := false
var movement := Vector2.ZERO

func held(name: String, down: bool) -> void:
	if name not in ["attack", "guard"]: return
	if edges.size() >= MAX_EDGES:
		release_all()
		return
	edges.append({"name": name, "value": down})

func action(name: String, value: Variant = null) -> void:
	if edges.size() < MAX_EDGES: edges.append({"name": name, "value": value})

func release_all() -> void:
	movement = Vector2.ZERO
	edges = [{"name": "attack", "value": false}, {"name": "guard", "value": false}]

func next_frame(match_id: String, epoch: String, acknowledged: int) -> Dictionary:
	if not pending.is_empty() and acknowledged < int(pending.seq): return pending.duplicate(true)
	sequence += 1
	var actions: Array = []
	if not edges.is_empty():
		var edge: Dictionary = edges.pop_front()
		match edge.name:
			"attack": attack = edge.value
			"guard": guard = edge.value
			_: actions.append(edge)
	pending = {"match": match_id, "epoch": epoch, "seq": sequence,
		"move": movement.limit_length(1), "attack": attack, "guard": guard, "actions": actions}
	return pending.duplicate(true)
