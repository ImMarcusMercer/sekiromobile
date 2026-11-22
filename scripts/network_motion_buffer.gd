class_name NetworkMotionBuffer
extends RefCounted

const DELAY_TICKS := 6.0
const MAX_FRAMES := 16
var frames: Array[Dictionary] = []
var last_sample_tick := -1.0

func clear() -> void:
	frames.clear()
	last_sample_tick = -1

func push(tick: int, poses: Dictionary, received_seconds: float, snap := false) -> void:
	if not frames.is_empty() and tick <= int(frames.back().tick): return
	if snap: clear()
	frames.append({"tick": tick, "poses": poses.duplicate(true), "received": received_seconds})
	if frames.size() > MAX_FRAMES: frames.pop_front()

func sample(now_seconds: float) -> Dictionary:
	if frames.is_empty(): return {}
	var newest: Dictionary = frames.back()
	var estimated_tick := float(newest.tick) + maxf(0, now_seconds - float(newest.received)) * 60.0
	var target := clampf(estimated_tick - DELAY_TICKS, float(frames.front().tick), float(newest.tick))
	target = maxf(target, last_sample_tick)
	last_sample_tick = target
	while frames.size() > 2 and float(frames[1].tick) <= target: frames.pop_front()
	var left: Dictionary = frames.front()
	var right: Dictionary = newest
	for frame in frames:
		if float(frame.tick) <= target: left = frame
		if float(frame.tick) >= target:
			right = frame
			break
	var weight := 0.0
	if right.tick != left.tick: weight = clampf((target - float(left.tick)) / float(right.tick - left.tick), 0, 1)
	var poses := {}
	for id in right.poses:
		var end: Dictionary = right.poses[id]
		var start: Dictionary = left.poses.get(id, end)
		poses[id] = {"position": start.position.lerp(end.position, weight),
			"facing": lerp_angle(start.facing, end.facing, weight)}
	return poses
