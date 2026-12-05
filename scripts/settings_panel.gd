class_name SettingsPanel
extends VBoxContainer

var section := ""
var list: VBoxContainer
var full_screen := false

func _ready() -> void:
	custom_minimum_size = Vector2.ZERO if full_screen else Vector2(420, 240)
	if not GamePreferences.current().binding_finished.is_connected(build): GamePreferences.current().binding_finished.connect(build)
	build()

func button(text: String, action: Callable, icon := "settings") -> Button:
	var control := Button.new()
	control.text = text
	control.icon = UIIcons.get_icon(icon)
	control.expand_icon = true
	control.add_theme_constant_override("icon_max_width", 22)
	control.add_theme_constant_override("h_separation", 12)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.custom_minimum_size = Vector2(0 if full_screen else 390, 48)
	list.add_child(control)
	control.pressed.connect(action)
	return control

func label(text: String) -> Label:
	var control := Label.new()
	control.text = text
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control.custom_minimum_size.x = 0 if full_screen else 390
	control.add_theme_font_size_override("font_size", 18)
	list.add_child(control)
	return control

func toggle(key: String, caption: String) -> void:
	var control := CheckButton.new()
	control.text = caption
	control.button_pressed = GamePreferences.current().data[key]
	list.add_child(control)
	control.toggled.connect(func(value):
		if GamePreferences.current().set_option(key, value) != OK: control.set_pressed_no_signal(not value)
	)

func slider(key: String, caption: String, minimum: float, maximum: float, step: float) -> void:
	var title := label("%s: %.2f" % [caption, float(GamePreferences.current().data[key])])
	var control := HSlider.new()
	control.custom_minimum_size = Vector2(0 if full_screen else 390, 44)
	control.min_value = minimum
	control.max_value = maximum
	control.step = step
	control.value = GamePreferences.current().data[key]
	list.add_child(control)
	control.value_changed.connect(func(value):
		if GamePreferences.current().set_option(key, value) != OK: title.text = "Could not save this setting."
		else:
			title.text = "%s: %.2f" % [caption, value]
			update_preset_title()
	)

func open_section(id: String) -> void:
	section = "controls" if id == "bindings" else id
	build()

func navigate_back() -> bool:
	if section.is_empty(): return false
	open_section("")
	return true

func open_mapping() -> void:
	get_tree().root.add_child(ButtonMappingEditor.new())

func build() -> void:
	if full_screen:
		var focused := get_viewport().gui_get_focus_owner()
		if focused is BaseButton and is_ancestor_of(focused): restore_setting_focus.call_deferred(str(focused.get("text")))
	for child in get_children(): remove_child(child); child.queue_free()
	var host: Node = self
	if full_screen:
		var row := HBoxContainer.new(); row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation",28); add_child(row)
		var rail := VBoxContainer.new(); rail.custom_minimum_size.x = 200; row.add_child(rail)
		for item in [["Graphics","graphics"],["Audio","sound"],["Touch Controls","touch"],["Controls","controls"],["Camera","camera"],["Gameplay","accessibility"],["About & Credits","credits"]]:
			var category := Button.new(); category.text = item[0]; category.custom_minimum_size.y = 48
			category.toggle_mode = true; category.set_pressed_no_signal(section == item[1])
			category.pressed.connect(func(): open_section(item[1]))
			rail.add_child(category)
		host = row
	var scroll := MenuScroll.new()
	scroll.custom_minimum_size = Vector2.ZERO if full_screen else Vector2(420, 224 if section.is_empty() else 200)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	host.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if section.is_empty():
		if full_screen:
			label("MAKE THE JOURNEY YOUR OWN")
			label("Choose a category. Changes save immediately and carry into your next encounter.")
			label("Only implemented graphics, audio, touch, camera and gameplay options are shown.")
			return
		for data in [["Touch Controls", "touch"], ["Graphics", "graphics"], ["Sound", "sound"], ["Controls", "controls"], ["Button Mapping", "mapping"], ["Camera", "camera"], ["Accessibility", "accessibility"], ["Asset Credits", "credits"]]:
			if data[1] == "mapping": button(data[0], open_mapping, data[1])
			else: button(data[0], func(): open_section(data[1]), data[1])
		return
	label(section.replace("_", " ").to_upper())
	match section:
		"credits":
			label("Mortal Blade: The Last Oath")
			var version := str(ProjectSettings.get_setting("application/config/version",""))
			label("Version "+version if not version.is_empty() else ("Development build" if OS.is_debug_build() else "Release build"))
			label("Godot "+Engine.get_version_info().string+" · "+NetworkManager.BUILD_COMPATIBILITY)
			label("Base character rig: Quaternius Universal Base Characters, CC0 1.0.")
			label("Environment textures: Poly Haven, CC0 1.0. Wood Planks by Amal Kumar; Rock Face 03 by Dario Barresi and Rico Cilliers; Pine Tree 01 texture maps by Rico Cilliers and Rob Tuytel; Kloofendal sky by Greg Zaal and Jarod Guest.")
			label("Particle Pack: Kenney Vleugels (Kenney.nl), CC0. Cinzel and the Noto Serif JP peril-glyph subset: SIL Open Font License 1.1; original notices retained in assets/fonts.")
			label("Samurai player: samurai by 小玉耀 (Xiaoyuyao), CC BY 4.0.")
			label("Katana included in Samurai: original model credits Glennosaurus. Adapted for this game: ground and duplicate sword removed, katana remounted, textures resized, and a compatibility pose adapter added. No creator endorsement implied.")
			var source_link := LinkButton.new()
			source_link.text = "Samurai model — original source"
			source_link.uri = "https://sketchfab.com/3d-models/samurai-3876ba2ad649407a9fcdc30f9484c2aa"
			list.add_child(source_link)
			var license_link := LinkButton.new()
			license_link.text = "Creative Commons Attribution 4.0"
			license_link.uri = "https://creativecommons.org/licenses/by/4.0/"
			list.add_child(license_link)
			var credits: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/boss_models/credits.json"))
			for entry in credits:
				label(str(entry.role).replace("_"," ").capitalize()+": "+str(entry.get("title",""))+" by "+str(entry.get("author","")))
				label(str(entry.get("license",""))+". "+str(entry.get("modifications","")))
				var link := LinkButton.new()
				link.text = "Original model source"
				link.uri = str(entry.get("source",""))
				list.add_child(link)
				if bool(entry.get("animation_hold",false)): label("Supplied wolf animation tracks removed; prototype mesh provenance review remains open.")
		"touch":
			slider("touch_scale", "Button and joystick size", 0.75, 1.4, 0.05)
			slider("touch_opacity", "Control opacity", 0.3, 1, 0.05)
			slider("joystick_deadzone", "Joystick dead zone", 0, 0.4, 0.02)
			slider("safe_margin", "Phone edge padding", 0, 48, 2)
			label("Notch protection is automatic on Android. Use Button Mapping to separate controls after enlarging them.")
			button("Button Mapping", open_mapping, "mapping")
		"graphics":
			label("Choose and unlock player characters in Main Menu > Store > Characters.")
			toggle("downloaded_boss_models", "Downloaded boss models (next match)")
			choice("warden_model", "Gate Warden appearance (next match)", ["Orc", "Giant Warrior"], ["orc", "giant"])
			label("Preset: " + str(GamePreferences.current().data.graphics_preset).capitalize()).set_meta("preset_title", true)
			for preset in ["low", "medium", "high"]:
				button(preset.capitalize(), func():
					if GraphicsQuality.set_preset(preset) == OK: build()
				)
			slider("render_scale", "3D render scale (UI stays sharp)", 0.5, 1.0, 0.05)
			choice("shadow_quality", "Shadows", ["Off", "Low", "High"], [0, 1, 2])
			choice("environment_detail","Environment detail",["Low","Medium","High"],[0,1,2])
			slider("vegetation_density","Vegetation density",.25,1.0,.05)
			choice("effects_quality","Environment effects",["Low","Medium","High"],[0,1,2])
			label("Environment changes apply while paused or on entering the next arena.")
			slider("particle_density", "Particle density", 0.25, 1.0, 0.05)
			choice("fps_limit", "Frame-rate limit", ["30 FPS", "60 FPS"], [30, 60])
			label("Lower settings can reduce heat and battery use. Frame rate depends on your device.")
		"sound":
			toggle("enable_sound", "Enable Sound")
			toggle("muted", "Mute combat effects only")
			slider("music_volume", "Music volume", 0, 1, 0.05)
			toggle("subtitles", "Dialogue subtitles / closed captions")
			slider("sfx_volume", "Effects volume", 0, 1, 0.05)
		"camera":
			slider("camera_distance", "Camera distance", 3.5, 8, 0.1)
			slider("camera_sensitivity", "Free-camera sensitivity", 0.3, 2, 0.1)
			toggle("invert_camera_y", "Invert vertical camera movement")
			toggle("reduced_motion", "Reduce camera shake and warning motion")
		"controls":
			button("Resize / move touch buttons", open_mapping, "mapping")
			list.add_child(ControlsReference.new())
			button("Show controls tutorial next time", func():
				if GamePreferences.current().set_option("controls_tutorial_dismissed", false) == OK: GameSession.current().controls_tutorial_shown = false
			, "controls")
		"accessibility":
			toggle("show_hints", "Show extra combat help text")
			if OS.is_debug_build(): toggle("ai_debug", "Show AI testing overlay")
			toggle("high_contrast", "High contrast combat bars")
			toggle("practice_feedback", "Practice counter feedback")
			toggle("pause_unfocused", "Pause when app loses focus")
			button("Restore default settings", func():
				if GamePreferences.current().commit(GamePreferences.current().defaults()) == OK: build()
			)
	if not full_screen:
		var back := button("Back to settings", func(): open_section(""), "back")
		list.remove_child(back)
		add_child(back)

func choice(key: String, caption: String, titles: Array, values: Array) -> void:
	var title := label(caption)
	if full_screen:
		var row := HBoxContainer.new(); list.add_child(row)
		var group := ButtonGroup.new()
		for index in titles.size():
			var option := Button.new(); option.text = str(titles[index]); option.custom_minimum_size.y = 48
			option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			option.toggle_mode = true; option.button_group = group
			option.set_pressed_no_signal(GamePreferences.current().data[key] == values[index])
			option.pressed.connect(func():
				if GamePreferences.current().set_option(key,values[index]) != OK: title.text = "Could not save this setting."
				update_preset_title())
			row.add_child(option)
		return
	var control := OptionButton.new()
	for text in titles: control.add_item(text)
	control.select(values.find(GamePreferences.current().data[key]))
	list.add_child(control)
	control.item_selected.connect(func(index):
		if GamePreferences.current().set_option(key, values[index]) != OK:
			title.text = "Could not save this setting."
			control.select(values.find(GamePreferences.current().data[key]))
		update_preset_title()
	)

func restore_setting_focus(caption: String) -> void:
	if not is_inside_tree(): return
	for b in find_children("*","BaseButton",true,false):
		if str(b.get("text")) == caption: b.grab_focus(); return

func update_preset_title() -> void:
	for child in list.get_children():
		if child.has_meta("preset_title"):
			child.text = "Preset: " + str(GamePreferences.current().data.graphics_preset).capitalize()
