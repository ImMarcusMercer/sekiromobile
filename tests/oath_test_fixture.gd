extends RefCounted

# Autoloads may read real user data on boot. Replace in-memory test state and
# redirect every possible write before constructing an encounter or simulator.
static func isolate(label: String) -> void:
	var prefix := "user://isshin_test_"+label+"_"
	var progress := PlayerProgress.current()
	progress.save_path = prefix+"profile.json"
	progress.data = progress.defaults()
	var preferences := GamePreferences.current()
	preferences.save_path = prefix+"preferences.cfg"
	preferences.data = preferences.defaults()
	preferences.data.base_character_model = "original"
	preferences.data.downloaded_boss_models = false
	# Legacy combat baselines; advanced AI and weapons have their own live suites.
	preferences.data.advanced_enemy_ai = false
	preferences.data.expanded_boss_weapons = false
	preferences.data.pause_unfocused = false
	var records := OfflineRecords.current()
	records.save_path = prefix+"records.json"
	records.records.clear()
	var session := GameSession.current()
	# Legacy suites deliberately retain their original visual baseline.
	session.base_character_choice = "original"
	session.save_path = prefix+"session.cfg"
	session.checkpoint_path = prefix+"checkpoint.dat"
	session.mode = "test"
	session.temporary_allowances.clear()
	session.pending_resume.clear()
	session.checkpoint.clear()
	session.trial_carry.clear()
	session.trial_index = 0
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
