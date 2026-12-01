extends SceneTree

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	await process_frame
	var network := NetworkManager.current()
	assert(network.cli_server and network.persistent_server and network.dedicated)
	assert(network.state == "lobby" and network.members.is_empty())
	network.idle_since = network.now() - 120
	network._process(0)
	assert(network.peer != null and network.state == "lobby","Persistent server must survive the empty-room timeout")
	network.leave()
	print("PASS persistent dedicated startup: no local fighter, empty room stays available, cleanup works")
	quit()
