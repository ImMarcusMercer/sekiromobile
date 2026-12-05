extends Button

var column: VBoxContainer
var caption: Label
var status: Label
var picture: TextureRect

func configure(title: String, subtitle: String, texture: Texture2D = null, wide_picture := false) -> void:
	text = ""
	tooltip_text = title+"\n"+subtitle
	set_meta("title",title)
	custom_minimum_size = Vector2(0,156 if wide_picture else 140)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 12; column.offset_right = -12
	column.offset_top = 10; column.offset_bottom = -10
	column.add_theme_constant_override("separation",6)
	picture = TextureRect.new()
	picture.texture = texture
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if wide_picture else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = 66 if wide_picture else 38
	column.add_child(picture)
	caption = Label.new(); caption.text = title
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size",18)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.max_lines_visible = 2
	column.add_child(caption)
	status = Label.new(); status.text = subtitle
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_font_size_override("font_size",15)
	status.add_theme_color_override("font_color",Color("#adb9b6"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.max_lines_visible = 2
	column.add_child(status)
	if texture == null: picture.hide()
	column.minimum_size_changed.connect(func(): custom_minimum_size.y = maxf(156 if wide_picture else 140,column.get_combined_minimum_size().y+20))

func select_card(selected: bool) -> void:
	if selected:
		add_theme_stylebox_override("normal",get_theme_stylebox("pressed","Button"))
		caption.add_theme_color_override("font_color",Color("#e4ca8a"))
	else:
		remove_theme_stylebox_override("normal")
		caption.remove_theme_color_override("font_color")
