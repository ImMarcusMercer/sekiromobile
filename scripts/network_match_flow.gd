class_name NetworkMatchFlow
extends Node

signal preparation_requested(config: Dictionary)
signal started(match_id: String)
signal cancelled(reason: String)

const LOAD_TIMEOUT := 60.0
const COUNTDOWN_TICKS := 60
var config: Dictionary = {}
var loaded: Dictionary = {}
var server_loaded := false
var deadline := 0.0
var countdown := 0

func reset() -> void:
	config.clear()
	loaded.clear()
	server_loaded = false
	deadline = 0
	countdown = 0

func begin(arena := 0, with_world := false) -> bool:
	var network = get_parent()
	if network.peer == null or not multiplayer.is_server() or network.state != "lobby" or not network.all_ready(): return false
	if arena < 0 or arena > 4: return false
	reset()
	config = {"id": network.online_match_id if not network.online_match_id.is_empty() else Crypto.new().generate_random_bytes(16).hex_encode(), "epoch": network.epoch,
		"arena": arena, "mode": "private_room", "rules": network.local_fingerprint,
		"participants": network.members.duplicate(true), "world": with_world}
	network.state = "loading"
	network.set_loading_transport(true)
	deadline = network.now() + LOAD_TIMEOUT
	for id in network.members:
		if id != 1: _prepare.rpc_id(id, config)
	# A phone host can block its main thread in model/shader initialization.
	# Send prepare now so the guest enters its loading timeout before that stall.
	network.flush_transport()
	network.status = "Preparing match..."
	network.changed.emit()
	preparation_requested.emit(config.duplicate(true))
	return true

@rpc("authority", "call_remote", "reliable", 0)
func _prepare(value: Dictionary) -> void:
	var network = get_parent()
	if network.state != "lobby" or value.size() != 7: return
	for key in ["id", "epoch", "arena", "mode", "rules", "participants", "world"]:
		if not value.has(key): return
	if not value.id is String or value.id.length() != 32 or value.epoch != network.epoch: return
	if value.rules != network.local_fingerprint or value.mode != "private_room": return
	if not value.arena is int or value.arena < 0 or value.arena > 4: return
	if value.participants != network.members: return
	if not value.world is bool: return
	reset()
	config = value.duplicate(true)
	network.state = "loading"
	network.set_loading_transport(true)
	network.status = "Preparing match..."
	deadline = network.now() + LOAD_TIMEOUT + 5.0
	network.changed.emit()
	preparation_requested.emit(config.duplicate(true))

# Called by the actual scene loader only after collision/content initialization.
# On a phone host this also marks its local presentation ready. Dedicated servers
# have no participant slot, but their simulation must still report readiness.
func scene_ready(id: String) -> void:
	var network = get_parent()
	if network.state != "loading" or config.get("id", "") != id: return
	if multiplayer.is_server():
		server_loaded = true
		if network.members.has(1): loaded[1] = true
		try_countdown()
	else: _loaded.rpc_id(1, network.epoch, id)

@rpc("any_peer", "call_remote", "reliable", 0)
func _loaded(room_epoch: String, id: String) -> void:
	var network = get_parent()
	if not multiplayer.is_server() or network.state != "loading": return
	var sender := multiplayer.get_remote_sender_id()
	if room_epoch != network.epoch or config.get("id", "") != id or not network.members.has(sender): return
	loaded[sender] = true
	try_countdown()

func try_countdown() -> void:
	var network = get_parent()
	if not server_loaded or loaded.size() != 2 or network.state != "loading": return
	countdown = COUNTDOWN_TICKS
	deadline = 0
	network.state = "countdown"
	network.status = "Match starts shortly..."
	for id in network.members:
		if id != 1: _countdown.rpc_id(id, network.epoch, config.id)
	network.changed.emit()

@rpc("authority", "call_remote", "reliable", 0)
func _countdown(room_epoch: String, id: String) -> void:
	var network = get_parent()
	if network.state != "loading" or room_epoch != network.epoch or config.get("id", "") != id: return
	network.state = "countdown"
	network.status = "Match starts shortly..."
	network.changed.emit()

func _physics_process(_delta: float) -> void:
	var network = get_parent()
	if network.peer == null or not multiplayer.is_server() or network.state != "countdown": return
	countdown -= 1
	if countdown > 0: return
	for id in network.members:
		if id != 1: _start.rpc_id(id, network.epoch, config.id)
	enter_running()

@rpc("authority", "call_remote", "reliable", 0)
func _start(room_epoch: String, id: String) -> void:
	var network = get_parent()
	if network.state != "countdown" or room_epoch != network.epoch or config.get("id", "") != id: return
	enter_running()

func enter_running() -> void:
	var network = get_parent()
	network.state = "running"
	network.set_loading_transport(false)
	deadline = 0
	network.status = "Match running."
	network.changed.emit()
	started.emit(config.id)

func abort(reason: String) -> void:
	var network = get_parent()
	if not multiplayer.is_server() or config.is_empty(): return
	for id in network.members:
		if id != 1 and id in multiplayer.get_peers(): _abort.rpc_id(id, network.epoch, config.id, reason)
	return_to_lobby(reason)

@rpc("authority", "call_remote", "reliable", 0)
func _abort(room_epoch: String, id: String, reason: String) -> void:
	var network = get_parent()
	if room_epoch != network.epoch or config.get("id", "") != id: return
	return_to_lobby(reason.left(160))

func return_to_lobby(reason: String) -> void:
	var network = get_parent()
	reset()
	network.state = "lobby"
	network.set_loading_transport(false)
	for member in network.members.values(): member.ready = false
	network.status = reason
	cancelled.emit(reason)
	network.changed.emit()

func _process(_delta: float) -> void:
	var network = get_parent()
	if deadline <= 0 or network.now() < deadline: return
	if multiplayer.is_server(): abort("Match loading timed out. Ready again to retry.")
	else: network.leave("Match startup timed out. Rejoin the room.")
