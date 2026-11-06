extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var profile := PlayerProgress.new()
	profile.save_path = "user://progress_save_smoke_%d.json" % OS.get_process_id()
	root.add_child(profile)
	assert(profile.stage_unlocked(1) and not profile.stage_unlocked(2))
	assert(profile.purchase_flask() == ERR_UNAVAILABLE)
	assert(profile.complete_stage(3, 3).error == ERR_UNAUTHORIZED)
	var result := profile.complete_stage(1, 2)
	assert(result.error == OK and result.credits == 20 and result.skill_points == 2)
	assert(profile.stage_unlocked(2))
	var original := profile.data.duplicate(true)
	assert(profile.complete_stage(1, 3).credits == 0)
	assert(profile.data == original)
	assert(profile.purchase_flask() == OK)
	assert(profile.purchase_flask() == OK)
	assert(profile.data.credits == 0 and profile.item_count("vitality_flask") == 2)
	assert(profile.consume_item("vitality_flask") == OK)
	profile.load_profile()
	assert(profile.item_count("vitality_flask") == 1)
	assert(profile.data.skill_points == 2 and profile.data.cleared_stages == [1])
	var normal_path := profile.save_path
	profile.save_path = "user://absent_progress_smoke_%d/profile.json" % OS.get_process_id()
	var before_failure := profile.data.duplicate(true)
	assert(profile.consume_item("vitality_flask") != OK)
	assert(profile.data == before_failure)
	profile.save_path = normal_path
	# A damaged primary falls back to a valid backup, while two damaged files fail closed.
	var file := FileAccess.open(normal_path, FileAccess.WRITE)
	file.store_string("broken primary")
	file.close()
	profile.load_profile()
	assert(profile.load_error == OK and profile.data.cleared_stages == [1])
	file = FileAccess.open(normal_path + ".bak", FileAccess.WRITE)
	file.store_string("broken backup")
	file.close()
	profile.load_profile()
	assert(profile.load_error == ERR_FILE_CORRUPT)
	assert(profile.complete_stage(1, 3).error == ERR_FILE_CORRUPT)
	assert(FileAccess.get_file_as_string(normal_path) == "broken primary")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(normal_path + suffix):
			assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(normal_path + suffix)) == OK)
	profile.queue_free()
	await process_frame
	print("PASS: sequential unlocks, idempotent first-clear rewards, atomic repeated saves, stock persistence, failed mutations, backup recovery, corrupt-save protection")
	quit()
