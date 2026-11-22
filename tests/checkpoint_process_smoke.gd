extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	var args := OS.get_cmdline_user_args()
	assert(args.size() == 2)
	var stem := "user://" + args[1]
	var session := GameSession.current()
	var progress := PlayerProgress.current()
	progress.save_path = stem + ".json"
	session.save_path = stem + ".cfg"
	session.checkpoint_path = stem + ".dat"
	progress.load_profile()
	GamePreferences.current().data.pause_unfocused = false
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	if args[0] == "write":
		var profile := progress.defaults()
		profile.inventory.vitality_flask = 2
		assert(progress.commit(profile) == OK)
		assert(session.start_campaign_stage(1) == OK)
		await process_frame
		await process_frame
		current_scene.player.hp = 450
		assert(session.save_checkpoint(current_scene) == OK)
		assert(session.activate_item("vitality_flask") == OK)
		print("Checkpoint committed; terminating this isolated test process.")
		OS.kill(OS.get_process_id())
	else:
		assert(session.resume_checkpoint() == OK)
		await process_frame
		await process_frame
		assert(current_scene.player.hp == 450)
		assert(progress.item_count("vitality_flask") == 1)
		assert(session.confirmed_sequence == 1)
		assert(progress.data.cleared_stages.is_empty())
		for extension in [".json", ".cfg", ".dat"]:
			for suffix in ["", ".bak", ".tmp"]:
				if FileAccess.file_exists(stem + extension + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(stem + extension + suffix))
		print("PASS: separate-process checkpoint recovery after forced termination; spent stock preserved and no rewards duplicated")
		quit()
