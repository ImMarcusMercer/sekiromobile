extends SceneTree

class RecordingAuthority extends CombatAuthority:
	var processed: Array[int] = []
	func apply_stream_event(entry: Dictionary, event: Dictionary) -> void:
		processed.append(int(event.id))
		super.apply_stream_event(entry,event)

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	check.call_deferred()

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("network_stream")
	root.get_node("CombatSound").effects_enabled = false
	var authority := RecordingAuthority.new()
	root.add_child(authority)
	authority.set_physics_process(false)
	assert(authority.configure("stream","epoch"))
	var actors: Array[Fighter] = []
	for index in range(2):
		var actor := Fighter.new()
		actor.is_player = true
		actor.combatant_state = CombatantState.private_practice("stream",index,["","",""],["vitality_flask",""])
		root.add_child(actor)
		actor.position = Vector3(index*20,5,0)
		assert(authority.register_fighter(11+index,actor))
		actors.append(actor)
	var driver := NetworkInputStream.new()
	var deliveries: Array[Dictionary] = []
	var receipts: Array[Dictionary] = []
	var ack := 0
	var packets := 0
	for step in range(180):
		match step:
			0: driver.held("attack",true)
			1: driver.held("attack",false)
			2: driver.held("guard",true)
			3: driver.held("guard",false)
			4: driver.action("jump")
			5: driver.action("heavy")
			6: driver.held("guard",true)
			7: driver.held("guard",false)
		driver.movement = Vector2(1 if step < 40 else -1,0)
		for receipt in receipts:
			if receipt.at <= step: ack = maxi(ack,receipt.ack)
		var packet := driver.next_packet("stream","epoch",ack)
		assert(not packet.is_empty() and var_to_bytes(packet).size() <= 2048)
		# 25% loss, varying delay/reordering, plus duplicate delivery.
		if step % 4 != 0:
			deliveries.append({"at":step+6+(step%3)*2,"packet":packet})
			if step % 7 == 0: deliveries.append({"at":step+14,"packet":packet})
		for delivery in deliveries:
			if delivery.at == step:
				authority.accept_stream_input(11,delivery.packet)
				packets += 1
		authority._physics_process(1.0/60)
		if step % 3 == 0 and step % 5 != 0 and step > 20:
			receipts.append({"at":step+6,"ack":authority.participants[11].event_ack})
		if step == 18:
			assert(ack == 0 and actors[0].move_axis == Vector2(1,0),"Movement must advance before any event acknowledgment")
	assert(authority.processed == [1,2,3,4,5,6,7,8],"Lost/reordered/duplicate packets must preserve exactly-once ordered actions")
	assert(ack == 8 and driver.inflight.is_empty())
	assert(actors[0].move_axis == Vector2(-1,0),"Fresh movement continues after changing direction")
	assert(not actors[0].guarding and not actors[0].light_held)
	var entry: Dictionary = authority.participants[11]
	var last_packet := int(entry.packet_seq)
	var invalid := {"match":"stream","epoch":"epoch","seq":last_packet+1,"move":Vector2.ZERO,"head":9,
		"events":[{"id":9,"name":"guard","value":true},{"id":10,"name":"invented","value":null}]}
	assert(not authority.accept_stream_input(11,invalid))
	assert(entry.packet_seq == last_packet and entry.event_received == 8 and entry.stream_move == Vector2(-1,0),"Malformed batch must not partially commit")
	invalid.events = [{"id":10,"name":"guard","value":true}]
	invalid.head = 10
	assert(not authority.accept_stream_input(11,invalid),"Missing event cannot be silently skipped")
	invalid.events = []
	invalid.head = 8
	invalid.move = Vector2(NAN,0)
	assert(not authority.accept_stream_input(11,invalid))
	invalid.move = Vector2.ZERO
	assert(not authority.accept_stream_input(99,invalid),"Unknown peer must not own another fighter")
	for step in range(31): authority._physics_process(1.0/60)
	assert(actors[0].move_axis == Vector2.ZERO and not actors[0].guarding,"Missing fresh movement must time out safely")
	var overflow := NetworkInputStream.new()
	for index in range(NetworkInputStream.MAX_PENDING): overflow.action("jump")
	assert(not overflow.next_packet("stream","epoch",0).is_empty())
	overflow.action("jump")
	assert(overflow.overflowed and overflow.next_packet("stream","epoch",0).is_empty(),"A stalled full event history must fail closed")
	authority.stop()
	for actor in actors: actor.queue_free()
	authority.queue_free()
	await process_frame
	print("PASS internet stream: fresh movement without ACK, ordered exactly-once edges under modeled loss/jitter/reordering/duplicates, malformed atomicity, timeout and bounded overflow; delivered packets=",packets)
	quit()
