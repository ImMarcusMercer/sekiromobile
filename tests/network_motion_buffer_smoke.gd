extends SceneTree

func poses(x: float, angle := 0.0) -> Dictionary:
	return {1: {"position": Vector3(x, 0, 0), "facing": angle}}

func _initialize() -> void:
	var buffer := NetworkMotionBuffer.new()
	buffer.push(0, poses(0), 0)
	buffer.push(3, poses(3), 0.05)
	buffer.push(6, poses(6), 0.1)
	var midway := buffer.sample(0.125)
	assert(is_equal_approx(midway[1].position.x, 1.5))
	buffer.push(3, poses(99), 0.13) # Reordered frame cannot overwrite newer history.
	assert(buffer.frames.size() == 3)
	assert(buffer.sample(5.0)[1].position.x == 6, "Packet gaps hold latest pose without extrapolation")
	buffer.push(9, poses(9), 5.1)
	assert(buffer.sample(5.1)[1].position.x >= 6, "Jitter must not rewind rendered movement")
	buffer.push(12, poses(100), 5.2, true)
	assert(buffer.sample(5.2)[1].position.x == 100, "Reset snaps teleports/heart transitions")
	buffer.clear()
	buffer.push(0, poses(0, deg_to_rad(179)), 0)
	buffer.push(6, poses(0, deg_to_rad(-179)), 0.1)
	assert(absf(buffer.sample(0.15)[1].facing) > 3, "Facing crosses the short arc")
	for tick in range(9, 150, 3): buffer.push(tick, poses(tick), float(tick) / 60)
	assert(buffer.frames.size() <= NetworkMotionBuffer.MAX_FRAMES)
	print("PASS motion buffer: interpolation, reordering, jitter, stalls, reset, angle wrap and bounds")
	quit()
