extends SceneTree

func _initialize() -> void:
	call_deferred("build")

func build() -> void:
	for player in [true, false]:
		var path := "res://assets/characters/animations/full_body_%s.tres" % ("player" if player else "enemy")
		if ResourceLoader.exists(path) and "--replace-authored" not in OS.get_cmdline_user_args():
			push_error("Existing full-body library preserved: " + path)
			quit(1)
			return
	for player in [true, false]:
		var actor := Fighter.new()
		actor.is_player = player
		actor.set_meta("generate_animation_library", true)
		root.add_child(actor)
		actor.set_physics_process(false)
		var library := actor.anim_player.get_animation_library("")
		var path := "res://assets/characters/animations/full_body_%s.tres" % ("player" if player else "enemy")
		assert(ResourceSaver.save(library, path) == OK)
		print("Saved editable full-body clips: ", library.get_animation_list().size(), " to ", path)
		actor.queue_free()
		await process_frame
	await process_frame
	quit()
