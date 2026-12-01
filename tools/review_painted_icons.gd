extends SceneTree

# Render the shipped Godot textures at illustration, menu and touch-icon sizes.
func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var backdrop := ColorRect.new()
	backdrop.color = Color("101719")
	backdrop.size = Vector2(1280,720)
	root.add_child(backdrop)
	var title := Label.new()
	title.text = "MORTAL BLADE  /  ITEMS & COMBAT ARTS"
	title.position = Vector2(32,16)
	title.add_theme_font_size_override("font_size",24)
	backdrop.add_child(title)
	var ids := UIIcons.PAINTED_IDS
	for index in range(ids.size()):
		var id: String = ids[index]
		var texture := UIIcons.get_icon(id)
		assert(UIIcons.is_painted(texture) and texture.get_size() == Vector2(192,192))
		var origin := Vector2(32+(index%3)*416,70+(index/3)*210)
		var caption := Label.new()
		caption.text = str(SkillCatalog.ITEMS.get(id,SkillCatalog.ARTS.get(id,{})).name)
		caption.position = origin
		caption.add_theme_font_size_override("font_size",20)
		backdrop.add_child(caption)
		for pair in [[128,0],[48,164],[32,260]]:
			var icon := TextureRect.new()
			icon.texture = texture
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.position = origin+Vector2(pair[1],38)
			icon.size = Vector2(pair[0],pair[0])
			backdrop.add_child(icon)
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://builds/validation/painted-icons")
	root.get_texture().get_image().save_png("res://builds/validation/painted-icons/icon-sizes.png")
	print("Rendered all nine shipped icons at 128px, 48px and 32px")
	quit()
