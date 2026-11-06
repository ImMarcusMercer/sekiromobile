class_name UITheme
extends RefCounted

static func dialog() -> Theme:
	var theme := Theme.new()
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#142126")
	panel.border_color = Color("#a28b60")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(10)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: panel.set_content_margin(side, 18)
	theme.set_stylebox("panel", "AcceptDialog", panel)
	var border := ThemeDB.get_default_theme().get_stylebox("embedded_border", "Window").duplicate() as StyleBoxFlat
	if border != null:
		border.bg_color = Color("#24343a")
		border.border_color = Color("#a28b60")
		theme.set_stylebox("embedded_border", "Window", border)
	theme.set_color("title_color", "Window", Color("#e4cf9e"))
	theme.set_color("font_color", "Label", Color("#eee7d7"))
	var button := StyleBoxFlat.new()
	button.bg_color = Color("#263a40")
	button.border_color = Color("#9c8962")
	button.set_border_width_all(1)
	button.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: button.set_content_margin(side, 10)
	theme.set_stylebox("normal", "Button", button)
	var hover := button.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#3a4b4e")
	theme.set_stylebox("hover", "Button", hover)
	theme.set_color("font_color", "Button", Color("#f1dfb7"))
	return theme
