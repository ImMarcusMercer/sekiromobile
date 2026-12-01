extends SceneTree

# Model only: actual client stream, symmetric tick-rounded latency, no loss,
# one server event processed per tick and snapshot ACKs every three ticks.
func _initialize() -> void:
	print("MODEL ONLY: streaming input, not a routed internet benchmark")
	for requested_rtt in [20,50,100,150,200]:
		var one_way := maxi(1,ceili(requested_rtt*60.0/2000.0))
		var driver := NetworkInputStream.new()
		var deliveries: Array[Dictionary] = []
		var receipts: Array[Dictionary] = []
		var queue: Array[Dictionary] = []
		var received := 0
		var processed := 0
		var acknowledged := 0
		var guard_tick := -1
		driver.held("attack",true)
		for tick in range(180):
			if tick == 1:
				driver.held("attack",false)
				driver.held("guard",true)
			for receipt in receipts:
				if receipt.at == tick: acknowledged = maxi(acknowledged,receipt.ack)
			deliveries.append({"at":tick+one_way,"packet":driver.next_packet("probe","epoch",acknowledged)})
			for delivery in deliveries:
				if delivery.at != tick: continue
				for event in delivery.packet.events:
					if event.id <= received: continue
					assert(event.id == received+1)
					queue.append(event)
					received = event.id
			if not queue.is_empty():
				var event: Dictionary = queue.pop_front()
				processed = event.id
				if event.name == "guard" and event.value:
					guard_tick = tick
					break
			if tick%3 == 0: receipts.append({"at":tick+one_way,"ack":processed})
		assert(guard_tick >= 0)
		var guard_ms := snappedf((guard_tick-1)*1000.0/60,0.1)
		if requested_rtt == 100: assert(guard_ms < 100,"Guard must no longer wait for multiple round trips")
		print(JSON.stringify({"requested_rtt_ms":requested_rtt,"modeled_rtt_ms":snappedf(one_way*2000.0/60,0.1),"guard_server_applied_ms":guard_ms}))
	print("PASS: action edges advance without a round trip between press/release/guard")
	quit()
