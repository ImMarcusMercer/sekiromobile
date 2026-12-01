class_name NetworkInputStream
extends RefCounted

# Movement advances every packet. Action edges have their own ordered IDs and
# remain redundant until the server acknowledges processing (not just receipt).
const MAX_PENDING := 24
const EVENTS_PER_PACKET := 8
var sequence := 0
var event_sequence := 0
var edges: Array[Dictionary] = []
var inflight: Array[Dictionary] = []
var movement := Vector2.ZERO
var overflowed := false

func enqueue(name: String, value: Variant) -> void:
	if overflowed: return
	if edges.size() + inflight.size() >= MAX_PENDING:
		overflowed = true # Caller closes the session rather than dropping actions.
		return
	edges.append({"name":name,"value":value})

func held(name: String, down: bool) -> void:
	if name in ["attack","guard"]: enqueue(name, down)

func action(name: String, value: Variant = null) -> void:
	enqueue(name, value)

func release_all() -> void:
	movement = Vector2.ZERO
	action("art_cancel")
	held("attack", false)
	held("guard", false)

func next_packet(match_id: String, epoch: String, acknowledged_event: int) -> Dictionary:
	while not inflight.is_empty() and int(inflight[0].id) <= acknowledged_event:
		inflight.pop_front()
	if overflowed: return {}
	for edge in edges:
		event_sequence += 1
		inflight.append({"id":event_sequence,"name":edge.name,"value":edge.value})
	edges.clear()
	sequence += 1
	return {"match":match_id,"epoch":epoch,"seq":sequence,
		"move":movement.limit_length(1),"head":event_sequence,
		"events":inflight.slice(0, EVENTS_PER_PACKET).duplicate(true)}
