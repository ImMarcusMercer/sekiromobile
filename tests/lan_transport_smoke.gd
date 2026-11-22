extends SceneTree

var role := "unit"
var test_port := 17777
var dedicated_test := false
var ready_seen := false
var release_at := 0.0
var network: NetworkManager
var original_profile: Dictionary

func _initialize() -> void:
	create_timer(20).timeout.connect(func(): print("FAIL LAN timeout: ", role); quit(1))
	call_deferred("check")

func check() -> void:
	network = NetworkManager.current()
	GamePreferences.current().data.pause_unfocused = false
	original_profile = PlayerProgress.current().data.duplicate(true)
	var args := OS.get_cmdline_user_args()
	for index in range(args.size()):
		if args[index] == "--role": role = args[index+1]
		if args[index] == "--test-port": test_port = int(args[index+1])
	dedicated_test = args.has("--dedicated-test")
	if role == "unit":
		assert(not NetworkManager.valid_ipv4("localhost"))
		assert(not NetworkManager.valid_ipv4("999.1.2.3"))
		assert(not NetworkManager.valid_ipv4("1.2.3"))
		assert(not NetworkManager.valid_ipv4("0.0.0.0"))
		assert(NetworkManager.valid_ipv4("127.0.0.1"))
		assert(network.join("bad address") == ERR_INVALID_PARAMETER)
		assert(network.state == "idle" and network.peer == null)
		assert(network.host(80) == ERR_INVALID_PARAMETER)
		assert(network.host(test_port, false, "127.0.0.1") == OK)
		var first_epoch := network.epoch
		network.set_ready(true)
		assert(not network.all_ready(), "One player cannot ready a two-player room")
		network.leave()
		assert(network.members.is_empty() and network.pending.is_empty() and network.peer == null)
		assert(network.host(test_port, false, "127.0.0.1") == OK)
		assert(first_epoch != network.epoch)
		network.leave()
		assert(network.join("127.0.0.1", test_port) == OK)
		network.deadline = network.now() - 1
		network._process(0)
		assert(network.state == "idle" and network.status.contains("timed out"))
		assert(PlayerProgress.current().data == original_profile)
		print("PASS LAN unit: IPv4/port validation, timeout, cancellation, fresh epochs, rehost and no profile changes")
		quit()
		return
	if role == "host":
		assert(network.host(test_port, dedicated_test, "127.0.0.1") == OK)
		print("LISTENING ", test_port)
	else:
		if role == "mismatch": network.local_fingerprint = "0".repeat(64)
		assert(network.join("127.0.0.1", test_port) == OK)
	while true:
		await process_frame
		if role == "timeout" and network.state == "idle":
			assert(network.status.contains("timed out") or network.status.contains("failed"))
			print("PASS LAN unreachable host: bounded connection failure and idle cleanup")
			quit()
			return
		if role == "observe_disconnect":
			if network.state == "lobby" and not ready_seen:
				ready_seen = true
				print("GUEST_JOINED")
			if ready_seen and network.state == "idle":
				assert(network.status.contains("disconnected"))
				assert(network.members.is_empty() and network.peer == null)
				print("PASS LAN host disconnect: safe return, cleared membership and transport")
				quit()
				return
			continue
		if role in ["mismatch", "extra"]:
			if network.state == "idle":
				assert(network.status.contains("Incompatible") if role == "mismatch" else network.status.contains("full"), network.status)
				print("PASS LAN rejection: ", role, " / ", network.status)
				quit()
				return
			continue
		if role == "host" and network.members.size() == 2 and not dedicated_test:
			network.set_ready(true)
		if role == "guest" and network.state == "lobby": network.set_ready(true)
		if network.all_ready() and not ready_seen:
			ready_seen = true
			release_at = network.now() + 3.0
			var slots := []
			for member in network.members.values(): slots.append(member.slot)
			slots.sort()
			assert(slots == [0,1])
			if dedicated_test: assert(not network.members.has(1), "Dedicated server has no fighter slot")
			print("READY_CONFIRMED ", role, " ", network.epoch)
		if role == "guest" and ready_seen and network.now() >= release_at:
			network.leave()
			assert(PlayerProgress.current().data == original_profile)
			print("PASS LAN guest: handshake, synchronized roster/readiness, leave, unchanged inventory")
			quit()
			return
		if role == "host" and ready_seen and network.members.size() == (0 if dedicated_test else 1):
			assert(not network.all_ready())
			if not dedicated_test: assert(not network.members[1].ready)
			network.leave()
			assert(PlayerProgress.current().data == original_profile)
			print("PASS LAN host: correct slots, readiness and guest-disconnect cleanup")
			quit()
			return
