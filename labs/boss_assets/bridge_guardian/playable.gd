extends "res://scripts/main.gd"

func _ready() -> void:
	# All progression and inventory files are isolated before the real scene runs.
	preload("res://tests/oath_test_fixture.gd").isolate("bridge_guardian_lab")
	var session := GameSession.current()
	GamePreferences.current().data.downloaded_boss_models = true
	session.mode = "reflection"
	session.boss_id = "bridge_guardian"
	session.base_character_choice = "samurai"
	session.dev_boss_test = true
	encounter_id = "bridge_guardian"
	super._ready()
	var adapter = enemy.base_character.get_node_or_null("ImportedBossSkin")
	if adapter == null:
		adapter = load("res://labs/boss_assets/bridge_guardian/bridge_skin.gd").new()
		enemy.base_character.add_child(adapter)
		adapter.setup(enemy)
	adapter.name = "BridgeSkinStudy"
	objective_label.text += "\nISOLATED SKIN STUDY — visual acceptance pending"
