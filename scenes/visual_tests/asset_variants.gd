extends RefCounted

# QA catalogue only. No campaign registry references this staged candidate.
const LOW := "res://scenes/visual_tests/generated/bridge_guardian_low.glb"
const MAPPING := {"low":"low","medium":"low","high":"low"}

static func resolve(preset: String) -> String:
	if not MAPPING.has(preset) or not ResourceLoader.exists(LOW): return ""
	return LOW
