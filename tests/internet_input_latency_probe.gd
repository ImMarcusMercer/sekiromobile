extends SceneTree

# Deterministic driver experiment, NOT a routed internet or ENet test.
# Model symmetric latency, 60 Hz inputs, 20 Hz snapshot acknowledgments,
# no packet loss/jitter, and immediate server processing on packet arrival.
func _initialize() -> void:
	print("MODEL ONLY: actual NetworkInputDriver with simulated RTT and snapshot acknowledgments")
	for rtt_ms in [20, 50, 100, 150, 200]:
		var driver := NetworkInputDriver.new()
		var one_way_ticks := maxi(1, ceili(float(rtt_ms) * 60.0 / 2000.0))
		var acknowledgments: Array[Dictionary] = []
		var acknowledged := 0
		var last_sequence := 0
		var guard_tick := -1
		driver.held("attack", true)
		for tick in range(180):
			if tick == 1:
				driver.held("attack", false)
				driver.held("guard", true)
			for receipt in acknowledgments:
				if int(receipt.tick) <= tick:
					acknowledged = maxi(acknowledged, int(receipt.seq))
			var frame := driver.next_frame("probe", "epoch", acknowledged)
			if int(frame.seq) == last_sequence:
				continue
			last_sequence = int(frame.seq)
			var server_tick := tick + one_way_ticks
			var snapshot_tick := ceili(float(server_tick) / 3.0) * 3
			acknowledgments.append({"tick":snapshot_tick + one_way_ticks,"seq":frame.seq})
			if frame.guard:
				guard_tick = tick
				assert(frame.seq == 3, "Attack press, attack release, guard consume separate acknowledged frames")
				break
		assert(guard_tick > 1)
		print(JSON.stringify({"requested_rtt_ms":rtt_ms,
			"modeled_rtt_ms":snappedf(one_way_ticks * 2000.0 / 60.0, 0.1),
			"guard_queue_ms":snappedf((guard_tick - 1) * 1000.0 / 60.0, 0.1),
			"guard_server_arrival_ms":snappedf((guard_tick - 1 + one_way_ticks) * 1000.0 / 60.0, 0.1)}))
	print("PASS: reproduced queued guard delay with the current production input driver")
	quit()
