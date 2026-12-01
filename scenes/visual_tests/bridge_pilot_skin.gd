extends "res://scripts/boss_models/bridge_skin.gd"

var pilot_scene: PackedScene

func create_skin_model() -> Node3D:
	assert(pilot_scene != null,"A staged candidate must load before test setup")
	return pilot_scene.instantiate()
