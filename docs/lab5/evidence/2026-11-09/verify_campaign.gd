extends "res://tests/campaign_smoke.gd"

func check() -> void:
	# The base test isolates profile, records and boss memories. Also isolate
	# checkpoints and settings so the assessment does not overwrite those saves.
	GameSession.current().checkpoint_path = "user://lab5_checkpoint_%d.dat" % OS.get_process_id()
	GameSession.current().checkpoint = {}
	GamePreferences.current().save_path = "user://lab5_preferences_%d.cfg" % OS.get_process_id()
	GamePreferences.current().data.pause_unfocused = false
	GamePreferences.current().data.controls_tutorial_dismissed = true
	await super.check()
