class_name OnlineSessionController
extends Node

signal changed

var backend: OnlineBackendClient
var account: Dictionary = {}
var room: Dictionary = {}
var notice := "Set up your private server to sign in."
var region := "local"
var local_development := false
var config_path := "user://online_connection.cfg"
var busy := false
var closing := false
var revision := 0
var operation := ""
var linked := false
var poll_at := 0.0
var previous_allocation := false

static func current() -> OnlineSessionController:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Online")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if NetworkManager.current().cli_server: return
	backend = OnlineBackendClient.new()
	add_child(backend)
	NetworkManager.current().changed.connect(network_changed)
	var file := ConfigFile.new()
	if file.load(config_path) == OK:
		region = str(file.get_value("connection","region","local"))
		local_development = bool(file.get_value("connection","local_development",false))
		if backend.configure(str(file.get_value("connection","url","")),str(file.get_value("connection","client_key","")),local_development):
			notice = "Sign in to your private server."

func configure_connection(url: String, key: String, selected_region: String, local_test: bool) -> bool:
	if busy or closing or not room.is_empty() or not account.is_empty(): return false
	var pattern := RegEx.new()
	pattern.compile("^[a-z0-9-]{1,24}$")
	if pattern.search(selected_region) == null or not backend.configure(url.strip_edges(),key.strip_edges(),local_test):
		notice = "Use a valid HTTPS server address and region."
		changed.emit()
		return false
	region = selected_region
	local_development = local_test
	var file := ConfigFile.new()
	file.set_value("connection","url",backend.endpoint)
	file.set_value("connection","client_key",backend.client_key)
	file.set_value("connection","region",region)
	file.set_value("connection","local_development",local_development)
	# Only public connection settings persist. Never email/password/session tokens.
	var saved := file.save(config_path)
	notice = "Connection saved. Sign in to continue." if saved == OK else "Connection set for this session; settings could not be saved."
	changed.emit()
	return true

func begin_request(name_: String) -> bool:
	if busy or closing or backend == null: return false
	busy = true
	operation = name_
	changed.emit()
	return true

func finish_request() -> void:
	busy = false
	operation = ""
	poll_at = Time.get_ticks_msec()/1000.0+2
	changed.emit()

func failure_notice(result: Dictionary, action: String) -> String:
	match int(result.get("status",0)):
		401: return "Your session ended. Sign in again."
		403: return "You cannot " + action + " for this room."
		404: return "Room not found or already closed."
		409: return "You already have an active room. Leave it before joining another."
		429: return "The room is full."
		503: return "No compatible server is available. Wait and try again, or leave the room."
		400: return "The request could not be accepted. Check the room code and game version."
	return "Could not " + action + ". Check the connection and try again."

func sign_in(email: String, password: String, create_account := false, username := "") -> void:
	if not account.is_empty() or not begin_request("login"): return
	var stamp := revision
	notice = "Creating account..." if create_account else "Signing in..."
	changed.emit()
	var result := await backend.authenticate_email(email.strip_edges(),password,create_account,username.strip_edges())
	password = ""
	if stamp != revision:
		finish_request()
		return
	if result.ok:
		result = await backend.get_account()
		if stamp == revision and result.ok and result.data.get("user") is Dictionary:
			var user: Dictionary = result.data.user.duplicate(true)
			var current := await backend.current_private_room()
			if stamp == revision:
				account = user
				notice = "Signed in. Create a room or enter an invitation code."
				if current.ok and current.data.get("room") is Dictionary:
					room = current.data.room.duplicate(true)
					previous_allocation = room.get("status","") == "allocated"
					notice = "Previous match found. Leave this room before starting a new match." if previous_allocation else "Your waiting room has been restored."
		elif stamp == revision:
			backend.clear_session()
			notice = failure_notice(result,"load your account")
	else:
		notice = "Sign-in failed. Check your email and password." if int(result.status) in [400,401,403] else failure_notice(result,"sign in")
	finish_request()

func accept_room_result(result: Dictionary, stamp: int, action: String) -> void:
	if stamp != revision:
		# Create/join/allocation may have committed after Back was pressed.
		# Clean up that server-owned room before the closing request completes.
		if result.ok and result.data.get("code") is String:
			await backend.leave_private_room(result.data.code)
		finish_request()
		return
	if result.ok:
		room = result.data.duplicate(true)
		previous_allocation = false
		notice = "Share the invitation code with your opponent." if room.users.size() == 1 else "Both players joined. The owner can start the private match."
	else: notice = failure_notice(result,action)
	finish_request()
	if not result.ok and int(result.get("status",0)) == 401:
		await leave_room("Your session ended. Sign in again.")
		backend.clear_session()
		account.clear()
		changed.emit()

func create_room() -> void:
	if account.is_empty() or not room.is_empty() or not begin_request("create"): return
	var stamp := revision
	await accept_room_result(await backend.create_private_room(region),stamp,"create a room")

func join_room(code: String) -> void:
	if account.is_empty() or not room.is_empty() or not begin_request("join"): return
	var stamp := revision
	await accept_room_result(await backend.join_private_room(code),stamp,"join the room")

func start_room() -> void:
	if previous_allocation or room.is_empty() or room.get("owner","") != account.get("id","") or not begin_request("allocate"): return
	var stamp := revision
	await accept_room_result(await backend.allocate_private_room(room.code),stamp,"start this match")
	if stamp == revision and not closing and room.get("status","") == "allocated": enter_room()

func enter_room() -> void:
	if previous_allocation or room.get("status","") != "allocated" or linked or not begin_request("ticket"): return
	var stamp := revision
	var result := await backend.private_join_ticket(room.code)
	if stamp == revision:
		if result.ok:
			var error := NetworkManager.current().join_authorized(result.data)
			if error != OK:
				linked = false
				notice = "The match server address or security configuration is invalid. Leave this room and try again."
			else:
				linked = true
				notice = "Connecting to the match server..."
		else: notice = failure_notice(result,"enter the match")
	result.clear()
	finish_request()

func leave_room(reason := "Room left.") -> void:
	if closing: return
	if room.is_empty() and not linked and not busy:
		revision += 1
		return
	closing = true
	revision += 1
	var code: String = room.get("code","")
	room.clear()
	previous_allocation = false
	if operation == "login": backend.clear_session()
	if linked:
		linked = false
		NetworkManager.current().leave(reason)
	notice = "Leaving room..." if not code.is_empty() else ("Cancelling request..." if busy else reason)
	changed.emit()
	while busy: await get_tree().process_frame
	if not code.is_empty():
		var result := await backend.leave_private_room(code)
		if not result.ok and int(result.status) != 404:
			reason = "Disconnected. Room cleanup could not be confirmed; it will expire automatically."
	closing = false
	notice = reason
	changed.emit()

func sign_out() -> void:
	if closing: return
	await leave_room()
	if not begin_request("logout"): return
	var result := await backend.logout()
	account.clear()
	notice = "Signed out." if result.ok else "Signed out on this device. Server logout could not be confirmed."
	finish_request()

func network_changed() -> void:
	if not linked: return
	var network := NetworkManager.current()
	if network.state == "idle":
		linked = false
		leave_room.call_deferred(network.status)
	else:
		notice = network.status
		changed.emit()

func _process(_delta: float) -> void:
	if backend == null or busy or closing or linked or room.is_empty() or account.is_empty(): return
	if Time.get_ticks_msec()/1000.0 >= poll_at: poll_room()

func poll_room() -> void:
	if room.is_empty() or not begin_request("poll"): return
	var stamp := revision
	var result := await backend.get_private_room(room.code)
	if stamp != revision:
		finish_request()
		return
	if result.ok:
		room = result.data.duplicate(true)
		if not previous_allocation: notice = "Waiting for your opponent to join." if room.users.size() == 1 else "Both players joined. The owner can start the private match."
	else: notice = failure_notice(result,"refresh the room")
	finish_request()
	if not result.ok and int(result.status) in [401,404]:
		await leave_room(notice)
		if int(result.status) == 401:
			backend.clear_session()
			account.clear()
			changed.emit()
	elif not previous_allocation and room.get("status","") == "allocated": enter_room()
