extends SceneTree

const OUTPUT := "res://store/google-play/"
const FONT = preload("res://assets/fonts/Cinzel.ttf")

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	build.call_deferred()

func label_at(parent: Node, caption: String, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = at
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func texture_at(parent: Node, image: Texture2D, at: Vector2, extent: Vector2) -> TextureRect:
	var control := TextureRect.new()
	control.texture = image
	control.position = at
	control.size = extent
	control.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	control.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(control)
	return control

func build() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	# Store icon keeps the existing vector mark. Fill the square; Play applies
	# the display mask, so the upload must not pre-round its outer corners.
	var svg := FileAccess.get_file_as_string("res://assets/ui/app_icon.svg").replace(' rx="100"',"")
	var source := FileAccess.open(OUTPUT+"app-icon-source.svg",FileAccess.WRITE)
	source.store_string(svg)
	source.close()
	var icon := Image.new()
	assert(icon.load_svg_from_string(svg) == OK)
	icon.convert(Image.FORMAT_RGBA8)
	assert(icon.save_png(OUTPUT+"mortal-blade-icon-512.png") == OK)
	# Isolate presentation work from the real campaign/profile.
	preload("res://tests/oath_test_fixture.gd").isolate("store_graphics")
	GameSession.current().base_character_choice = "samurai"
	root.size = Vector2i(2048,1000)
	root.content_scale_size = Vector2i(1024,500)
	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	for canvas in menu.find_children("*","CanvasLayer",true,false): canvas.hide()
	menu.set_process(false)
	menu.hero.rotation_degrees.y = 130
	menu.hero.position.x = 1.38
	# A clean portrait backdrop avoids turning menu dressing into a claimed arena.
	for node in menu.get_children():
		if node is MeshInstance3D: node.hide()
		elif node is WorldEnvironment: node.environment.background_color = Color("17232b")
		elif node is DirectionalLight3D: node.light_energy = 1.8
	menu.get_node("PortraitFill").light_energy = 1.4
	menu.camera.position = Vector3(.20,2.48,4.15)
	menu.camera.fov = 34
	menu.camera.look_at(Vector3(.20,1.78,0))
	menu.get_node("MenuEmbers").emitting = false
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var composition := Control.new()
	composition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(composition)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,.42,.62,1])
	gradient.colors = PackedColorArray([Color("10151bf8"),Color("10151be8"),Color("10151b60"),Color("10151b08")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2.ZERO
	texture.fill_to = Vector2.RIGHT
	texture_at(composition,texture,Vector2.ZERO,Vector2(1024,500)).stretch_mode = TextureRect.STRETCH_SCALE
	var shade := Gradient.new()
	shade.colors = PackedColorArray([Color("10151b00"),Color("10151bf0")])
	var fade := GradientTexture2D.new()
	fade.gradient = shade
	fade.fill_from = Vector2(0,.5)
	fade.fill_to = Vector2(0,1)
	texture_at(composition,fade,Vector2.ZERO,Vector2(1024,500)).stretch_mode = TextureRect.STRETCH_SCALE
	texture_at(composition,preload("res://assets/ui/mortal_blade_mark.svg"),Vector2(32,128),Vector2(540,166))
	label_at(composition,"MORTAL",Vector2(60,135),68,Color("f1e9d6"))
	label_at(composition,"BLADE",Vector2(60,211),68,Color("f1e9d6"))
	label_at(composition,"T H E   L A S T   O A T H",Vector2(65,311),19,Color("cbb78a"))
	var line := ColorRect.new()
	line.position = Vector2(65,365)
	line.size = Vector2(348,1)
	line.color = Color("cbb78a66")
	composition.add_child(line)
	label_at(composition,"ATTACK. DEFLECT. PREVAIL.",Vector2(65,389),15,Color("d0c9b9"))
	for frame in range(20): await process_frame
	await RenderingServer.frame_post_draw
	var feature := root.get_texture().get_image()
	feature.resize(1024,500,Image.INTERPOLATE_LANCZOS)
	feature.convert(Image.FORMAT_RGB8)
	assert(feature.save_png(OUTPUT+"mortal-blade-feature-1024x500.png") == OK)
	print("EXPORTED Play graphics: 512x512 RGBA icon and 1024x500 RGB feature graphic")
	quit()
