extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/ui/thumbnails")
	var manifest := []
	for id in ["ember_rooftop","reed_field","celestial_court","ravine_bridge","echo_monastery"]:
		var source: String = "res://docs/maps_pass2_evidence/"+str(id)+"-pass2-high-wide.png"
		var image := Image.load_from_file(source)
		assert(image != null)
		image.resize(640,360,Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/ui/thumbnails/"+id+".png")
		manifest.append({"thumbnail":id+".png","source":source,"provenance":"Actual Godot GL Compatibility map pass 2 screenshot","modification":"Resized to 640x360; no generated/concept imagery"})
	var file := FileAccess.open("res://assets/ui/thumbnails/sources.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"\t")); file.close()
	quit()
