extends SceneTree

func _initialize() -> void:
	var author = preload("res://scripts/oath_animations.gd")
	var library: AnimationLibrary = author.build()
	var result := ResourceSaver.save(library,author.OUTPUT)
	assert(result == OK)
	print("Saved ",library.get_animation_list().size()," editable oath clips with contact markers")
	quit()
