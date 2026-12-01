extends SceneTree

# Keep full-resolution originals out of the runtime import/export. Only resize
# and pad here; the artwork and its transparency come from the source images.
func _initialize() -> void:
	for id in UIIcons.PAINTED_IDS:
		var original: String = "res://art_sources/ui_icons/"+id+".png"
		if not FileAccess.file_exists(original): original = "res://art_sources/arsenal_icons/"+id+".png"
		var source := Image.load_from_file(original)
		assert(source != null and not source.is_empty(),"Missing source icon: "+id)
		assert(source.detect_alpha() != Image.ALPHA_NONE,"Icon requires transparency: "+id)
		source.convert(Image.FORMAT_RGBA8)
		var factor := 176.0 / maxf(source.get_width(),source.get_height())
		source.resize(maxi(1,roundi(source.get_width()*factor)),maxi(1,roundi(source.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
		var runtime := Image.create(192,192,false,Image.FORMAT_RGBA8)
		runtime.fill(Color.TRANSPARENT)
		runtime.blit_rect(source,Rect2i(Vector2i.ZERO,source.get_size()),(Vector2i(192,192)-source.get_size())/2)
		assert(runtime.save_png("res://assets/ui/painted_icons/"+id+".png") == OK)
		print("Prepared "+id+": 192px RGBA")
	quit()
