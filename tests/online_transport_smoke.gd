extends SceneTree

const HOSTNAME := "mb-local.test"
const MARKER := "MORTAL_BLADE_PRIVATE_PAYLOAD_8cb275d6"
var crypto := Crypto.new()
var key: CryptoKey
var certificate: X509Certificate

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	run.call_deferred()

func run() -> void:
	key = crypto.generate_rsa(2048)
	certificate = crypto.generate_self_signed_certificate(key,"CN="+HOSTNAME+",O=Mortal Blade Test,C=PH")
	if OS.get_cmdline_user_args().has("--write-fixture"):
		var directory := OS.get_environment("MB_TEST_TLS_DIR")
		assert(not directory.is_empty())
		DirAccess.make_dir_recursive_absolute(directory)
		assert(key.save(directory+"/game.key") == OK)
		assert(certificate.save(directory+"/game.crt") == OK)
		print("PASS DTLS fixture: fresh test-only identity written to the isolated run directory")
		quit()
		return
	assert(not OnlineTransport.valid_descriptor({"transport":"plain"}))
	assert(not OnlineTransport.valid_descriptor({"transport":OnlineTransport.VERSION,"tls_name":"https://invalid/path","tls_certificate":"-----BEGIN CERTIFICATE-----\nAA==\n-----END CERTIFICATE-----\n"}))
	assert(NetworkManager.current().join_authorized({"server":{"host":"127.0.0.1","port":19477},"ticket":"test","join_secret":"a".repeat(64),"nonce":"b".repeat(32)}) == ERR_INVALID_PARAMETER)
	assert(NetworkManager.current().peer == null,"An online endpoint without protection must never open a socket")
	await connection_case("verified",certificate,HOSTNAME,true)
	await connection_case("wrong-name",certificate,"different.test",false)
	var other_key := crypto.generate_rsa(2048)
	var other := crypto.generate_self_signed_certificate(other_key,"CN="+HOSTNAME+",O=Mortal Blade Test,C=PH")
	await connection_case("wrong-trust",other,HOSTNAME,false)
	certificate = crypto.generate_self_signed_certificate(key,"CN="+HOSTNAME+",O=Mortal Blade Test,C=PH","20140101000000","20150101000000")
	await connection_case("expired",certificate,HOSTNAME,false)
	certificate = crypto.generate_self_signed_certificate(key,"CN="+HOSTNAME+",O=Mortal Blade Test,C=PH")
	await connection_case("plaintext",null,"",false)
	print("PASS protected transport: real UDP DTLS, encrypted first datagram/application payload, duplicate/tamper rejection, certificate/hostname/expiry verification and no plaintext downgrade")
	quit()

func connection_case(label: String, trust: X509Certificate, name_: String, expected: bool) -> void:
	var server := ENetConnection.new()
	assert(server.create_host_bound("127.0.0.1",19477,4,5) == OK)
	assert(server.dtls_server_setup(TLSOptions.server(key,certificate)) == OK)
	# A real UDP relay inspects what crosses the wire, without decrypting it.
	var front := PacketPeerUDP.new()
	var back := PacketPeerUDP.new()
	assert(front.bind(19479,"127.0.0.1") == OK)
	assert(back.connect_to_host("127.0.0.1",19477) == OK)
	var client := ENetMultiplayerPeer.new()
	assert(client.create_client("127.0.0.1",19479,3) == OK)
	if trust != null: assert(client.host.dtls_client_setup(name_,TLSOptions.client(trust)) == OK)
	var address_port := 0
	var sent := false
	var received := 0
	var first := PackedByteArray()
	var last_cipher := PackedByteArray()
	var injected := false
	var deadline := Time.get_ticks_msec()+(2000 if expected else 1000)
	while Time.get_ticks_msec() < deadline:
		if client.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED: break
		client.poll()
		while front.get_available_packet_count() > 0:
			var bytes := front.get_packet()
			address_port = front.get_packet_port()
			if first.is_empty(): first = bytes.duplicate()
			if trust != null:
				assert(bytes.size() >= 3 and bytes[0] in [20,21,22,23,25] and bytes[1] == 254,"First and subsequent datagrams must be DTLS records")
				assert(not bytes.hex_encode().contains(MARKER.to_utf8_buffer().hex_encode()),"Application marker leaked onto the wire")
				if bytes[0] == 23: last_cipher = bytes.duplicate()
			back.put_packet(bytes)
		while back.get_available_packet_count() > 0:
			var bytes := back.get_packet()
			if address_port > 0:
				front.set_dest_address("127.0.0.1",address_port)
				front.put_packet(bytes)
		var event := server.service()
		if event[0] == ENetConnection.EVENT_CONNECT: assert(expected,"Untrusted client reached ENet admission: "+label)
		if event[0] == ENetConnection.EVENT_RECEIVE:
			var bytes: PackedByteArray = event[1].get_packet()
			if bytes.hex_encode().contains(MARKER.to_utf8_buffer().hex_encode()): received += 1
		if expected and client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not sent:
			client.set_target_peer(1)
			assert(client.put_packet(MARKER.to_utf8_buffer()) == OK)
			sent = true
		if received == 1 and not injected and not last_cipher.is_empty():
			back.put_packet(last_cipher) # Replayed encrypted record.
			var corrupted := last_cipher.duplicate()
			# Give the forged record an unseen DTLS sequence so it tests record
			# authentication, rather than only the duplicate-record replay filter.
			corrupted[10] = (corrupted[10]+64)%256
			corrupted[corrupted.size()-1] ^= 1
			back.put_packet(corrupted)
			injected = true
			deadline = Time.get_ticks_msec()+200
		await process_frame
	assert(received == (1 if expected else 0),"Unexpected application delivery: "+label)
	if expected: assert(sent and injected,"Replay/tamper probes must actually be exercised")
	assert(not first.is_empty())
	client.close()
	server.destroy()
	front.close()
	back.close()
	print("DTLS CASE ",label,": PASS")
