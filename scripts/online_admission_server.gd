class_name OnlineAdmissionServer
extends Node

# Dedicated-only service credentials come from the process environment, never
# from an APK, room ticket or client RPC. Claims are verified/consumed by Nakama.
var client: OnlineBackendClient
var server_id := ""
var boot := ""
var registered := false
var last_success := 0.0
var heartbeat_at := 0.0
var heartbeat_busy := false
var allocated_code := ""
var recycling := false
var bind_address := "0.0.0.0"
var accepting_connections := false
var retired_code := ""
var transport_options: TLSOptions
var transport_descriptor: Dictionary = {}

func configure() -> bool:
	var protection := OnlineTransport.server_configuration()
	if protection.is_empty(): return false
	transport_options = protection.options
	transport_descriptor = protection.descriptor
	server_id = OS.get_environment("MB_SERVER_ID")
	boot = Crypto.new().generate_random_bytes(16).hex_encode()
	client = OnlineBackendClient.new()
	add_child(client)
	return not server_id.is_empty() and client.configure(OS.get_environment("MB_BACKEND_URL"),
		OS.get_environment("MB_BACKEND_RUNTIME_KEY"),OS.get_environment("MB_LOCAL_DEVELOPMENT") == "1")

func call_backend(id: String, payload: Dictionary) -> Dictionary:
	payload = payload.duplicate(true)
	payload.server_id = server_id
	payload.boot = boot
	var result := await client.request_json("/v2/rpc/"+id,HTTPClient.METHOD_POST,JSON.stringify(payload),client.basic_authorization())
	if result.ok:
		var decoded: Variant = JSON.parse_string(str(result.data.get("payload","")))
		if not decoded is Dictionary: return client.failure("Invalid admission response")
		result.data = decoded
	return result

func register_server(port: int, rules: String, bind_ip: String) -> bool:
	bind_address = bind_ip
	var host_ip := OS.get_environment("MB_SERVER_PUBLIC_IPV4")
	if not NetworkManager.valid_ipv4(host_ip): return false
	# Socket/configuration are ready before publishing idle capacity. Admission
	# still requires the backend's committed live generation and valid ticket.
	last_success = Time.get_ticks_msec()/1000.0
	heartbeat_at = last_success+10
	registered = true
	accepting_connections = true
	var registration := transport_descriptor.duplicate(true)
	registration.merge({"host":host_ip,"port":port,"rules":rules,"region":OS.get_environment("MB_SERVER_REGION")})
	var result := await call_backend("mb_server_register",registration)
	registered = result.ok
	accepting_connections = result.ok
	last_success = Time.get_ticks_msec()/1000.0
	heartbeat_at = last_success+5
	return registered

func claim(ticket: String, proof: String, challenge: String, peer_id: int) -> Dictionary:
	# Separate request node per admission, so a heartbeat/another peer cannot
	# turn an otherwise valid claim into a shared HTTPRequest 'busy' failure.
	var temporary := OnlineBackendClient.new()
	add_child(temporary)
	if not temporary.configure(client.endpoint,client.client_key,OS.get_environment("MB_LOCAL_DEVELOPMENT") == "1"):
		temporary.queue_free()
		return {"ok":false}
	var body := {"server_id":server_id,"boot":boot,"ticket":ticket,"proof":proof,"challenge":challenge,"peer_id":peer_id}
	var result := await temporary.request_json("/v2/rpc/mb_server_claim",HTTPClient.METHOD_POST,JSON.stringify(body),temporary.basic_authorization())
	temporary.queue_free()
	if result.ok:
		var decoded: Variant = JSON.parse_string(str(result.data.get("payload","")))
		if not decoded is Dictionary: return {"ok":false}
		result.data = decoded
	return result

func _process(_delta: float) -> void:
	if not registered or recycling: return
	var now := Time.get_ticks_msec()/1000.0
	if now-last_success >= 20:
		# Stop serving before the backend's 30-second lease can expire/reassign.
		registered = false
		accepting_connections = false
		NetworkManager.current().leave("Online server lost its backend lease.")
		get_tree().quit(1)
		return
	if now >= heartbeat_at and not heartbeat_busy:
		heartbeat_at = now+5
		heartbeat()

func heartbeat() -> void:
	heartbeat_busy = true
	var result := await call_backend("mb_server_heartbeat",{})
	heartbeat_busy = false
	if not result.ok: return
	last_success = Time.get_ticks_msec()/1000.0
	allocated_code = str(result.data.get("room",""))
	if result.data.get("shutdown",false):
		accepting_connections = false
		registered = false
		NetworkManager.current().leave("Online server stopped for maintenance.")
		get_tree().quit()
	elif result.data.get("recycle",false): recycle.call_deferred(allocated_code)

func drain() -> bool:
	var result := await call_backend("mb_server_drain",{})
	if result.ok and NetworkManager.current().members.is_empty(): accepting_connections = false
	return result.ok

func recycle(code: String) -> void:
	if recycling: return
	recycling = true
	accepting_connections = false
	retired_code = code
	var network := NetworkManager.current()
	network.leave("Private online room closed.")
	if network.host(network.port,true,bind_address) != OK:
		get_tree().quit(1)
		return
	# New socket is ready before release atomically publishes idle capacity.
	# Old room claims remain blocked locally even during the release request.
	accepting_connections = true
	var result := await call_backend("mb_server_release",{"code":code})
	if not result.ok:
		registered = false
		accepting_connections = false
		get_tree().quit(1)
		return
	allocated_code = ""
	recycling = false
	last_success = Time.get_ticks_msec()/1000.0
