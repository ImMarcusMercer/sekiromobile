class_name NetworkManager
extends Node

signal changed

const PROTOCOL_VERSION := 1
const DEFAULT_PORT := 7777
const CONNECT_TIMEOUT := 8.0
const HANDSHAKE_TIMEOUT := 5.0
const BUILD_COMPATIBILITY := "1.6.0-lan-presentation-8"

var state := "idle"
var status := "Choose Host or enter the host's local IPv4 address."
var epoch := ""
var members: Dictionary = {}
var pending: Dictionary = {}
var peer: ENetMultiplayerPeer
var dedicated := false
var cli_server := false
var port := DEFAULT_PORT
var local_fingerprint := ""
var deadline := 0.0
var idle_since := 0.0
var ready_times: Dictionary = {}
var match_flow: NetworkMatchFlow
var practice_world: NetworkPracticeWorld
var input_rates: Dictionary = {}
var last_input_send := -1000

static func current() -> NetworkManager:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Network")

static func valid_ipv4(address: String) -> bool:
	var parts := address.split(".")
	if parts.size() != 4: return false
	for part in parts:
		if part.is_empty() or part.length() > 3: return false
		for character in part:
			if character < "0" or character > "9": return false
		if int(part) > 255: return false
	return int(parts[0]) > 0 and int(parts[0]) < 224 and address != "255.255.255.255"

static func fingerprint() -> String:
	# Exported scripts may be binary/remapped: never read source .gd files to
	# compute compatibility. Hash runtime data plus an explicit code-contract ID.
	var rules := {"build": BUILD_COMPATIBILITY, "hp": CombatRules.MAX_HP,
		"posture": CombatRules.MAX_POSTURE, "hearts": CombatRules.STARTING_HEARTS,
		"deflect": CombatRules.DEFLECT_WINDOW, "block": CombatRules.BLOCK_POSTURE_MULTIPLIER,
		"deathblow_window": CombatRules.DEATHBLOW_WINDOW, "sweep_lock": CombatRules.SWEEP_HIT_LOCK,
		"arts": SkillCatalog.ARTS, "items": SkillCatalog.ITEMS, "moves": BossMoveCatalog.MOVES,
		"bosses": BossMovesets.PROFILES}
	return JSON.stringify(rules).sha256_text()

func now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	match_flow = NetworkMatchFlow.new()
	match_flow.name = "MatchFlow"
	add_child(match_flow)
	match_flow.preparation_requested.connect(prepare_world)
	match_flow.cancelled.connect(func(_reason): clear_world())
	local_fingerprint = fingerprint()
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(func(): leave("Connection failed. Check Wi-Fi, address and port."))
	multiplayer.server_disconnected.connect(func(): leave("Host disconnected. You can host or join another room."))
	var args := OS.get_cmdline_user_args()
	cli_server = args.has("--server")
	if cli_server:
		dedicated = true
		var bind_address := "0.0.0.0"
		var selected_port := DEFAULT_PORT
		for index in range(args.size()):
			if args[index] in ["--port", "--bind"]:
				if index + 1 >= args.size(): get_tree().quit(1); return
				if args[index] == "--port":
					if not args[index+1].is_valid_int(): get_tree().quit(1); return
					selected_port = int(args[index+1])
				else: bind_address = args[index+1]
		start_cli.call_deferred(selected_port, bind_address)

func start_cli(selected_port: int, bind_address: String) -> void:
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	CombatAudio.stop_effects()
	var result := host(selected_port, true, bind_address)
	print("LAN server: ", status, " / protocol ", PROTOCOL_VERSION, " / rules ", local_fingerprint)
	if result != OK: get_tree().quit(1)

func host(selected_port := DEFAULT_PORT, server_only := false, bind_address := "0.0.0.0") -> Error:
	leave("")
	if selected_port < 1024 or selected_port > 65535 or (bind_address != "0.0.0.0" and not valid_ipv4(bind_address)):
		status = "Use a port from 1024 to 65535 and a valid bind address."
		changed.emit()
		return ERR_INVALID_PARAMETER
	dedicated = server_only
	# All room traffic is server-routed; clients never address each other.
	(multiplayer as SceneMultiplayer).server_relay = false
	peer = ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_address)
	# Extra transport slots allow a clear room-full rejection after handshake.
	var result := peer.create_server(selected_port, 4, 3)
	if result != OK:
		leave("Cannot host on this port. It may already be in use.")
		return result
	multiplayer.multiplayer_peer = peer
	port = selected_port
	epoch = Crypto.new().generate_random_bytes(16).hex_encode()
	state = "lobby"
	idle_since = now()
	if not dedicated: members[1] = new_member(0)
	status = "Hosting private LAN room on UDP %d. Waiting for players." % port
	changed.emit()
	return OK

func join(address: String, selected_port := DEFAULT_PORT) -> Error:
	leave("")
	address = address.strip_edges()
	if not valid_ipv4(address) or selected_port < 1024 or selected_port > 65535:
		status = "Enter a valid IPv4 address and a port from 1024 to 65535."
		changed.emit()
		return ERR_INVALID_PARAMETER
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_client(address, selected_port, 3)
	if result != OK:
		leave("Could not create a connection. Check Wi-Fi and retry.")
		return result
	multiplayer.multiplayer_peer = peer
	port = selected_port
	state = "connecting"
	deadline = now() + CONNECT_TIMEOUT
	status = "Connecting to %s:%d..." % [address, port]
	changed.emit()
	return OK

func leave(message := "Room closed. You can host or join again.") -> void:
	# Invalidate state before closing transport: late callbacks cannot re-admit peers.
	state = "idle"
	clear_world()
	if match_flow != null: match_flow.reset()
	epoch = ""
	members.clear()
	pending.clear()
	ready_times.clear()
	deadline = 0
	if peer != null: peer.close()
	peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	dedicated = false
	status = message
	changed.emit()

func _connected() -> void:
	if state != "connecting": return
	peer.get_peer(1).set_timeout(8, 1500, 5000)
	status = "Connected. Checking room compatibility..."
	changed.emit()

func _peer_connected(id: int) -> void:
	if peer == null or not multiplayer.is_server(): return
	if state != "lobby":
		reject(id, "Match already preparing or running. Join after it ends.")
		return
	peer.get_peer(id).set_timeout(8, 1500, 5000)
	pending[id] = now() + HANDSHAKE_TIMEOUT
	_challenge.rpc_id(id, epoch)

@rpc("authority", "call_remote", "reliable", 0)
func _challenge(room_epoch: String) -> void:
	if state != "connecting" or room_epoch.length() != 32: return
	epoch = room_epoch
	_hello.rpc_id(1, PROTOCOL_VERSION, local_fingerprint, epoch)

@rpc("any_peer", "call_remote", "reliable", 0)
func _hello(version: int, rules: String, room_epoch: String) -> void:
	if peer == null or not multiplayer.is_server() or state != "lobby": return
	var sender := multiplayer.get_remote_sender_id()
	if not pending.has(sender): return
	if room_epoch != epoch: reject(sender, "Room changed. Please reconnect."); return
	if version != PROTOCOL_VERSION or rules.length() != 64 or rules != local_fingerprint:
		reject(sender, "Incompatible game version or combat rules. Install the same build.")
		return
	if members.size() >= 2: reject(sender, "Room full. This practice room supports two players."); return
	pending.erase(sender)
	var slot := 0
	for member in members.values():
		if member.slot == 0: slot = 1
	members[sender] = new_member(slot)
	for member in members.values(): member.ready = false
	publish()

func reject(id: int, reason: String) -> void:
	pending.erase(id)
	_rejected.rpc_id(id, reason)
	var old_epoch := epoch
	get_tree().create_timer(0.15).timeout.connect(func():
		if peer != null and epoch == old_epoch and id in multiplayer.get_peers(): peer.disconnect_peer(id))

@rpc("authority", "call_remote", "reliable", 0)
func _rejected(reason: String) -> void:
	if state != "connecting": return
	leave.call_deferred(reason.left(160))

func publish() -> void:
	status = "Both players ready. The host can start practice." if all_ready() else "Players %d/2. Mark Ready when connected." % members.size()
	for id in members:
		if id != 1 and id in multiplayer.get_peers() and peer.get_peer(id).get_state() == ENetPacketPeer.STATE_CONNECTED:
			_roster.rpc_id(id, epoch, members)
	changed.emit()

@rpc("authority", "call_remote", "reliable", 0)
func _roster(room_epoch: String, roster: Dictionary) -> void:
	if state not in ["connecting", "lobby"] or epoch != room_epoch or roster.size() > 2: return
	if not roster.has(multiplayer.get_unique_id()): return
	members = roster.duplicate(true)
	state = "lobby"
	deadline = 0
	status = "Both players ready. Waiting for practice to start." if all_ready() else "Players %d/2. Mark Ready when connected." % members.size()
	changed.emit()

func all_ready() -> bool:
	if members.size() != 2: return false
	for member in members.values():
		if not member.ready: return false
	return true

func set_ready(value: bool) -> void:
	if state != "lobby" or peer == null: return
	if multiplayer.is_server(): apply_ready(1, value)
	else: _ready_request.rpc_id(1, epoch, value)

@rpc("any_peer", "call_remote", "reliable", 0)
func _ready_request(room_epoch: String, value: bool) -> void:
	if peer == null or not multiplayer.is_server() or room_epoch != epoch: return
	apply_ready(multiplayer.get_remote_sender_id(), value)

func apply_ready(id: int, value: bool) -> void:
	if state != "lobby": return
	if not members.has(id) or now() - float(ready_times.get(id, -10.0)) < 0.2: return
	if members[id].ready == value: return
	ready_times[id] = now()
	members[id].ready = value
	publish()

func _peer_disconnected(id: int) -> void:
	if peer == null or not multiplayer.is_server(): return
	pending.erase(id)
	ready_times.erase(id)
	if members.erase(id):
		if state in ["loading", "countdown", "running", "finished"]: match_flow.abort("Opponent disconnected. Match cancelled.")
		for member in members.values(): member.ready = false
		publish()
	idle_since = now()

func _process(_delta: float) -> void:
	if state == "connecting" and now() >= deadline:
		leave("Connection timed out. Check the host IP, Wi-Fi and UDP port.")
	if peer == null or not multiplayer.is_server(): return
	for id in pending.keys():
		if now() >= float(pending[id]): reject(id, "Compatibility handshake timed out.")
	if cli_server and state == "lobby" and all_ready(): match_flow.begin(0, true)
	if cli_server and members.is_empty() and pending.is_empty() and now() - idle_since > 60:
		print("LAN server: empty room timeout.")
		leave()
		get_tree().quit()

func lan_addresses() -> String:
	var addresses: Array[String] = []
	for address in IP.get_local_addresses():
		if valid_ipv4(address) and not address.begins_with("127.") and not address.begins_with("169.254."): addresses.append(address)
	return ", ".join(addresses) if not addresses.is_empty() else "No local IPv4 address found. Connect to Wi-Fi."

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and state != "idle":
		leave("Connection closed while the app was in the background. Rejoin the room.")

func prepare_world(config: Dictionary) -> void:
	if not config.get("world", false): return
	clear_world()
	practice_world = NetworkPracticeWorld.new()
	practice_world.name = "PracticeWorld"
	practice_world.config = config.duplicate(true)
	add_child(practice_world)

func clear_world() -> void:
	input_rates.clear()
	last_input_send = -1000
	if is_instance_valid(practice_world):
		if practice_world.authority != null: practice_world.authority.stop()
		remove_child(practice_world)
		practice_world.queue_free()
	practice_world = null

# Stop-and-wait sender: retry the same frame until its snapshot acknowledgment,
# then advance seq. This bounds edge delivery without reliable movement queues.
func submit_match_input(frame: Dictionary) -> bool:
	if state != "running" or not is_instance_valid(practice_world): return false
	var milliseconds := Time.get_ticks_msec()
	if milliseconds - last_input_send < 16: return false
	last_input_send = milliseconds
	var packet := var_to_bytes(frame)
	if packet.size() > 2048: return false
	if multiplayer.is_server(): return route_input(1, packet)
	_input_packet.rpc_id(1, packet)
	return true

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _input_packet(packet: PackedByteArray) -> void:
	if peer == null or not multiplayer.is_server(): return
	route_input(multiplayer.get_remote_sender_id(), packet)

func route_input(sender: int, packet: PackedByteArray) -> bool:
	if state != "running" or not members.has(sender) or not is_instance_valid(practice_world): return false
	if practice_world.authority == null or packet.size() > 2048: return false
	var second := int(Time.get_ticks_msec() / 1000)
	var rate: Dictionary = input_rates.get(sender, {"second": second, "count": 0})
	if rate.second != second: rate = {"second": second, "count": 0}
	rate.count += 1
	input_rates[sender] = rate
	if rate.count > 120: return false
	var decoded: Variant = bytes_to_var(packet)
	if not decoded is Dictionary: return false
	return practice_world.authority.accept_input(sender, decoded)

@rpc("authority", "call_remote", "reliable", 0)
func _initial_state(value: Dictionary) -> void:
	if is_instance_valid(practice_world): practice_world.apply_snapshot(value)

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _world_state(packet: PackedByteArray) -> void:
	if state != "running" or not is_instance_valid(practice_world) or packet.size() > 8192: return
	var unpacked := packet.decompress_dynamic(16384, FileAccess.COMPRESSION_DEFLATE)
	if unpacked.is_empty(): return
	var decoded: Variant = bytes_to_var(unpacked)
	if decoded is Dictionary: practice_world.apply_snapshot(decoded)

@rpc("authority", "call_remote", "reliable", 0)
func _match_result(value: Dictionary) -> void:
	if state in ["running", "finished"] and is_instance_valid(practice_world): practice_world.apply_result(value)

@rpc("authority", "call_remote", "reliable", 0)
func _execution_impact(value: Dictionary) -> void:
	if state == "running" and is_instance_valid(practice_world): practice_world.apply_impact(value)

func new_member(slot: int) -> Dictionary:
	return {"slot": slot, "ready": false,
		"arts": ["whirlwind", "piercing_gale", "iron_descent"],
		"items": ["vitality_flask", "steadfast_charm"]}

func set_loadout(arts: Array, items: Array) -> void:
	if state != "lobby" or peer == null: return
	if multiplayer.is_server(): apply_loadout(1, arts, items)
	else: _loadout_request.rpc_id(1, epoch, arts, items)

@rpc("any_peer", "call_remote", "reliable", 0)
func _loadout_request(room_epoch: String, arts: Array, items: Array) -> void:
	if peer == null or not multiplayer.is_server() or room_epoch != epoch: return
	apply_loadout(multiplayer.get_remote_sender_id(), arts, items)

func apply_loadout(sender: int, arts: Array, items: Array) -> void:
	if state != "lobby" or not members.has(sender): return
	if CombatantState.private_practice(epoch, members[sender].slot, arts, items) == null: return
	if members[sender].arts == arts and members[sender].items == items: return
	members[sender].arts = arts.duplicate()
	members[sender].items = items.duplicate()
	for member in members.values(): member.ready = false
	publish()

@rpc("authority", "call_remote", "reliable", 0)
func _combat_feedback(event: Dictionary) -> void:
	if state == "running" and is_instance_valid(practice_world): practice_world.apply_feedback(event)
