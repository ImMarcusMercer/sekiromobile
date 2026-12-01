class_name OnlineBackendClient
extends Node

# Initial Nakama REST adapter. Sessions live only in memory until a platform
# keystore adapter exists; no local economic save or administrative key is used.
var endpoint := ""
var client_key := ""
var token := ""
var refresh_token := ""
var expires_at := 0
var revision := 0
var busy := false

func clear_session() -> void:
	revision += 1
	token = ""
	refresh_token = ""
	expires_at = 0

func configure(base_url: String, public_client_key: String, local_development := false) -> bool:
	var clean := base_url.trim_suffix("/")
	var pattern := RegEx.new()
	pattern.compile("^https://[A-Za-z0-9.-]+(:[0-9]{1,5})?$")
	var valid := pattern.search(clean) != null
	if local_development and OS.is_debug_build():
		pattern.compile("^http://(127\\.0\\.0\\.1|localhost)(:[0-9]{1,5})?$")
		valid = valid or pattern.search(clean) != null
	if not valid or public_client_key.is_empty() or public_client_key.contains("\n") or public_client_key.contains("\r"): return false
	clear_session()
	endpoint = clean
	client_key = public_client_key
	return true

func failure(message: String, status := 0) -> Dictionary:
	return {"ok":false,"status":status,"error":message,"data":{}}

func request_json(path: String, method: HTTPClient.Method, body: Variant, authorization: String) -> Dictionary:
	if endpoint.is_empty(): return failure("Backend is not configured")
	if busy: return failure("Another account request is in progress")
	busy = true
	var request := HTTPRequest.new()
	request.timeout = 8.0
	request.body_size_limit = 1048576
	request.max_redirects = 0 # Do not forward credentials to another endpoint.
	add_child(request)
	var headers := PackedStringArray(["Content-Type: application/json","Authorization: " + authorization])
	var error := request.request(endpoint + path, headers, method, "" if body == null else JSON.stringify(body))
	if error != OK:
		request.queue_free()
		busy = false
		return failure("Account request could not start")
	var response: Array = await request.request_completed
	request.queue_free()
	busy = false
	if response[0] != HTTPRequest.RESULT_SUCCESS: return failure("Backend connection failed")
	var status := int(response[1])
	if status < 200 or status >= 300:
		# Never surface raw server responses containing account/session details.
		return failure("Account request rejected",status)
	var text_body: String = (response[3] as PackedByteArray).get_string_from_utf8()
	var decoded: Variant = {} if text_body.is_empty() else JSON.parse_string(text_body)
	if not decoded is Dictionary: return failure("Invalid backend response",status)
	return {"ok":true,"status":status,"error":"","data":decoded}

func basic_authorization() -> String:
	return "Basic " + Marshalls.utf8_to_base64(client_key + ":")

func accept_session(data: Dictionary) -> bool:
	if not data.get("token") is String or not data.get("refresh_token") is String: return false
	var parts: PackedStringArray = data.token.split(".")
	if parts.size() != 3 or data.refresh_token.is_empty(): return false
	var encoded := parts[1].replace("-","+").replace("_","/")
	while encoded.length() % 4 != 0: encoded += "="
	var claims: Variant = JSON.parse_string(Marshalls.base64_to_utf8(encoded))
	# Expiry is a scheduling hint only. The trusted backend verifies signatures.
	if not claims is Dictionary or not claims.get("exp") is float and not claims.get("exp") is int: return false
	if int(claims.exp) <= int(Time.get_unix_time_from_system()): return false
	token = data.token
	refresh_token = data.refresh_token
	expires_at = int(claims.exp)
	return true

func authenticate_email(email: String, password: String, create_account := false, username := "") -> Dictionary:
	if email.is_empty() or password.is_empty(): return failure("Email and password are required")
	var expected_revision := revision
	var path := "/v2/account/authenticate/email?create=" + ("true" if create_account else "false")
	if not username.is_empty(): path += "&username=" + username.uri_encode()
	var result := await request_json(path,HTTPClient.METHOD_POST,{"email":email,"password":password},basic_authorization())
	if expected_revision != revision: return failure("Account request cancelled")
	if result.ok and not accept_session(result.data): return failure("Invalid account session")
	# Return no tokens to UI/log callers.
	if result.ok: result.data = {"authenticated":true}
	return result

func refresh_session() -> Dictionary:
	if refresh_token.is_empty(): return failure("Sign in required")
	var expected_revision := revision
	var result := await request_json("/v2/account/session/refresh",HTTPClient.METHOD_POST,{"token":refresh_token},basic_authorization())
	if expected_revision != revision: return failure("Account request cancelled")
	if result.ok and not accept_session(result.data): return failure("Invalid refreshed session")
	if not result.ok and result.status in [401,403]: clear_session()
	if result.ok: result.data = {"authenticated":true}
	return result

func get_account() -> Dictionary:
	if token.is_empty(): return failure("Sign in required")
	if expires_at <= int(Time.get_unix_time_from_system()) + 30:
		var renewed := await refresh_session()
		if not renewed.ok: return renewed
	var expected_revision := revision
	var result := await request_json("/v2/account",HTTPClient.METHOD_GET,null,"Bearer " + token)
	if expected_revision != revision: return failure("Account request cancelled")
	if not result.ok and result.status == 401: clear_session()
	return result

func service_status() -> Dictionary:
	return await account_rpc("mb_status",{})

func account_rpc(id: String, payload: Dictionary) -> Dictionary:
	if token.is_empty(): return failure("Sign in required")
	if expires_at <= int(Time.get_unix_time_from_system()) + 30:
		var renewed := await refresh_session()
		if not renewed.ok: return renewed
	var expected_revision := revision
	var result := await request_json("/v2/rpc/" + id.uri_encode(),HTTPClient.METHOD_POST,JSON.stringify(payload),"Bearer " + token)
	if expected_revision != revision: return failure("Account request cancelled")
	if result.ok:
		var decoded_payload: Variant = JSON.parse_string(str(result.data.get("payload","")))
		if not decoded_payload is Dictionary: return failure("Invalid service response")
		result.data = decoded_payload
	return result

func create_private_room(region := "local") -> Dictionary:
	return await account_rpc("mb_room_create",{"rules":NetworkManager.fingerprint(),"region":region})

func join_private_room(code: String) -> Dictionary:
	return await account_rpc("mb_room_join",{"code":code.strip_edges().to_lower(),"rules":NetworkManager.fingerprint()})

func get_private_room(code: String) -> Dictionary:
	return await account_rpc("mb_room_get",{"code":code})

func current_private_room() -> Dictionary:
	return await account_rpc("mb_room_current",{})

func leave_private_room(code: String) -> Dictionary:
	return await account_rpc("mb_room_leave",{"code":code})

func allocate_private_room(code: String) -> Dictionary:
	return await account_rpc("mb_room_allocate",{"code":code})

func private_join_ticket(code: String) -> Dictionary:
	return await account_rpc("mb_room_ticket",{"code":code})

func logout() -> Dictionary:
	var old_token := token
	var old_refresh := refresh_token
	clear_session() # Local logout succeeds even if the backend is unreachable.
	if old_token.is_empty(): return {"ok":true,"status":0,"error":"","data":{}}
	return await request_json("/v2/session/logout",HTTPClient.METHOD_POST,{"token":old_token,"refresh_token":old_refresh},"Bearer " + old_token)
