class_name ArenaBuilder
extends Node3D

# Five historical-fantasy layouts with reversible imported visual kits.
# The original primitive bodies remain responsible for gameplay collision.
const SIZE := 24.0
var style := 0
var mats := {}
var ravine_visual: Node3D
static var use_ravine_upgrade := true # Reversible visual-only fallback for QA.
static var use_map_upgrade := true # Entire map art pass can be reverted independently.
static var use_edge_safety := true
var map_visual: Node3D
var encounter_theme := ""

func _material(hex: String, rough := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var key := hex + str(rough) + str(metallic)
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metallic
	mats[key] = m
	return m

func block(n: String, p: Vector3, s: Vector3, c: String, collision := false, angle := Vector3.ZERO) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collision else Node3D.new()
	root.name = n
	root.set_meta("arena_part",n)
	root.position = p
	root.rotation_degrees = angle
	add_child(root)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = s
	visual.mesh = mesh
	visual.material_override = _material(c)
	root.add_child(visual)
	if collision:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = s
		col.shape = shape
		root.add_child(col)
	return root

func cylinder(n: String, p: Vector3, radius: float, height: float, c: String, sides := 8) -> void:
	var m := MeshInstance3D.new()
	m.name = n
	m.set_meta("arena_part",n)
	m.position = p
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	m.mesh = mesh
	m.material_override = _material(c)
	add_child(m)

func orb(n: String, p: Vector3, scale_: Vector3, c: String) -> void:
	var m := MeshInstance3D.new()
	m.name = n
	m.set_meta("arena_part",n)
	m.position = p
	m.scale = scale_
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	m.mesh = mesh
	m.material_override = _material(c)
	add_child(m)

func build(index: int) -> void:
	style = posmod(index, 5)
	mats.clear()
	for c in get_children(): c.queue_free()
	match style:
		0: _rooftop()
		1: _grassland()
		2: _celestial()
		3: _bridge()
		4: _monastery()
	if use_map_upgrade:
		for child in get_children():
			if child is Node3D: child.hide()
		map_visual = load("res://scripts/environments/authored_map_visual.gd").new()
		map_visual.map_id = ["ember_rooftop","reed_field","celestial_court","ravine_bridge","echo_monastery"][style]
		if style == 1 and encounter_theme == "twin_beasts": map_visual.map_id = "hunt_ground"
		add_child(map_visual)
	_lighting()
	if use_edge_safety:
		var safety:=ArenaSafety.new()
		safety.configure(style)
		add_child(safety)

func _lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "SingleMobileSun"
	sun.rotation_degrees = Vector3(-52, -34, 0)
	sun.light_energy = 1.12 if style == 0 else 1.38
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 20.0
	sun.shadow_normal_bias = 1.0
	add_child(sun)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = [Color("#9b7070"), Color("#b5bdaf"), Color("#a9c5d4"), Color("#6c8794"), Color("#465b60")][style]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = [Color("#c9a6a1"), Color("#c4c4b3"), Color("#d2d4ee"), Color("#b6c7d0"), Color("#adc9bd")][style]
	env.ambient_light_energy = 0.78
	# The upgraded bridge installs its own panorama and reflection source.
	# Avoid allocating a temporary second sky before bridge-specific setup.
	if not use_map_upgrade and (style != 3 or not use_ravine_upgrade): CharacterSurfaceQuality.light_reflections(env)
	world.environment = env
	add_child(world)
	if use_map_upgrade and is_instance_valid(map_visual):
		map_visual.call("configure_lighting",world,sun)
	elif style == 3 and use_ravine_upgrade and is_instance_valid(ravine_visual):
		# Pass the newly built resources directly: queued old arena nodes may
		# still have the same names until the end of the current frame.
		ravine_visual.call("configure_lighting",world,sun)

func _bridge() -> void:
	block("RavineBridge", Vector3(0, -0.3, 0), Vector3(11, 0.6, 30), "#79685a", true)
	for x in [-5.4, 5.4]:
		block("BridgeRail", Vector3(x, 0.65, 0), Vector3(0.3, 1.3, 30), "#423d3c", true)
		for z in range(-14, 15, 4):
			block("BridgePost", Vector3(x, 1.1, z), Vector3(0.6, 2.2, 0.6), "#625b52")
	for z in [-14.5, 14.5]: block("BridgeEnd", Vector3(0, 1, z), Vector3(11, 2, 0.4), "#575450", true)
	for z in range(-14, 15): block("BridgeBoard", Vector3(0, 0.025, z), Vector3(10.5, 0.04, 0.06), "#453d38")
	for x in [-12, 12]:
		block("RavineCliff", Vector3(x, -2, -6), Vector3(10, 8, 45), "#53616a")
		block("FarCliff", Vector3(x * 2, 3, -25), Vector3(13, 16, 10), "#697a81")
	if use_ravine_upgrade and not use_map_upgrade:
		# Keep every existing collision body/shape. Replace only render geometry.
		for child in get_children():
			if child is Node3D: child.hide()
		var visual: Node3D = load("res://scenes/environments/RavineBridgeVisual.tscn").instantiate()
		ravine_visual = visual
		add_child(visual)

func _monastery() -> void:
	block("MonasteryFloor", Vector3(0, -0.3, 0), Vector3(26, 0.6, 26), "#6c7772", true)
	for x in [-12, 12]: block("MonasteryWall", Vector3(x, 1.5, 0), Vector3(0.7, 3, 26), "#344846", true)
	for z in [-12, 12]: block("MonasteryWall", Vector3(0, 1.5, z), Vector3(26, 3, 0.7), "#344846", true)
	for x in [-7, 7]:
		for z in [-6, 6]:
			block("ShelteringPillar", Vector3(x, 1.8, z), Vector3(1.2, 3.6, 1.2), "#39413d", true)
			block("PillarRoof", Vector3(x, 3.8, z), Vector3(3, 0.4, 3), "#202e30")
	for z in [-10, 10]:
		block("ShrineSteps", Vector3(0, 0.12, z), Vector3(5, 0.24, 2), "#8e9788")
		block("ShrineAltar", Vector3(0, 0.8, z), Vector3(2, 1.6, 0.7), "#4c5246", true)

func _rooftop() -> void:
	block("RooftopCombatDeck", Vector3(0,-0.35,0), Vector3(24,0.7,24), "#57403d", true)
	# Dark timber decking with regular seams and warm highlights.
	for i in range(23):
		var x := -11.5 + float(i)
		block("WeatheredPlank_%02d" % i, Vector3(x,0.018,0), Vector3(0.91,0.045,23.6), "#77534a" if i%3 else "#8b6251")
	for z in [-10.9,10.9]:
		block("Parapet",Vector3(0,0.45,z),Vector3(24,0.9,0.55),"#49302d",true)
	for x in [-10.9,10.9]:
		block("Parapet",Vector3(x,0.45,0),Vector3(0.55,0.9,24),"#49302d",true)
	for x in [-9.5,9.5]:
		for z in [-9.5,9.5]:
			block("LacqueredPillar",Vector3(x,2.3,z),Vector3(0.7,4.6,0.7),"#382427")
			block("PillarBase",Vector3(x,0.3,z),Vector3(1.25,0.6,1.25),"#9a8172")
			block("PillarCap",Vector3(x,4.65,z),Vector3(1.3,0.35,1.3),"#bd9a72")
	for z in [-9.5,9.5]:
		block("RoofBeam",Vector3(0,4.85,z),Vector3(22,0.65,0.65),"#3e2c30")
		for x in [-7.5,-4.5,-1.5,1.5,4.5,7.5]:
			block("RoofRafter",Vector3(x,5.3,z),Vector3(0.28,0.8,2.1),"#30272c",false,Vector3(15 if z<0 else -15,0,0))
	# Distant pagoda silhouettes give depth without expensive meshes.
	for x in [-18.0,18.0]:
		for tier in range(3):
			var y := 2.0 + tier*2.2
			block("DistantTower",Vector3(x,y,-22),Vector3(5.5-tier,2,5.5-tier),"#57454a")
			block("PagodaEave",Vector3(x,y+1.1,-22),Vector3(7-tier,0.35,7-tier),"#282d35")
	# Decorative banners outside the central fighting space.
	for x in [-8.0,8.0]:
		block("HangingBanner",Vector3(x,3.15,-9.6),Vector3(1.4,2.1,0.08),"#9c443a")

func _grassland() -> void:
	block("FieldGround",Vector3(0,-0.42,0),Vector3(42,0.8,42),"#586e43",true)
	block("DistantLowlands",Vector3(0,-1.0,-27),Vector3(110,1.0,32),"#708363")
	# Small tufts use only two crossed thin boxes; keep the central duel area readable.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261031
	var groups: Array = [[], [], []]
	for i in range(175):
		var x := rng.randf_range(-19.0,19.0)
		var z := rng.randf_range(-19.0,19.0)
		if Vector2(x,z).length() < 5.5: continue
		var h := rng.randf_range(0.24,0.62)
		var basis := Basis.from_euler(Vector3(0, rng.randf_range(0, PI), rng.randf_range(-0.25, 0.25))).scaled(Vector3(0.075, h, 0.035))
		groups[i % 3].append(Transform3D(basis, Vector3(x, h * 0.5, z)))
	for group in range(3):
		var batch := MultiMeshInstance3D.new()
		batch.name = "ReedBatch%d" % group
		batch.multimesh = MultiMesh.new()
		batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		batch.multimesh.mesh = BoxMesh.new()
		(batch.multimesh.mesh as BoxMesh).size = Vector3.ONE
		batch.multimesh.instance_count = groups[group].size()
		for i in range(groups[group].size()): batch.multimesh.set_instance_transform(i, groups[group][i])
		batch.material_override = _material(["#b7a66c", "#8c9855", "#a4a66b"][group])
		add_child(batch)
	for i in range(11):
		var x := -19.0 + i*3.8
		block("FarRidge",Vector3(x,0.5,-27),Vector3(3.5,2.0+float(i%4),7),"#829177",false,Vector3(0,0,12))
	for i in range(7):
		var x := -16.0 + i*5.1
		var z := -16.0 if i%2 else 15.5
		cylinder("WindBentTreeTrunk",Vector3(x,1.0,z),0.16,2.0,"#544d42")
		orb("TreeCrown",Vector3(x,2.4,z),Vector3(1.5,0.7,1.0),"#6d785b")
	# Stone memorial markers and worn path.
	for i in range(9):
		var z := -16.0 + i*4.0
		block("WornPathStone",Vector3(0,0.025,z),Vector3(1.7,0.04,2.1),"#8d9079")
	for x in [-13.0,13.0]:
		block("WeatheredMarker",Vector3(x,0.95,7),Vector3(0.8,1.9,0.6),"#777c72")

func _celestial() -> void:
	block("PearlStonePlatform",Vector3(0,-0.4,0),Vector3(25,0.8,25),"#c6c4b8",true)
	for i in range(13):
		var x := -11.5 + i*1.9
		block("PolishedInlay",Vector3(x,0.016,0),Vector3(0.055,0.025,23),"#9baeb0")
	for z in [-11.5,11.5]:
		block("GoldEdge",Vector3(0,0.08,z),Vector3(24,0.16,0.16),"#c4a66c")
	for x in [-11.5,11.5]:
		block("GoldEdge",Vector3(x,0.08,0),Vector3(0.16,0.16,24),"#c4a66c")
	# Shallow reflective-looking pools are opaque pastel materials for mobile rendering.
	for x in [-8.5,8.5]:
		for z in [-8.5,8.5]:
			block("SkyPool",Vector3(x,0.022,z),Vector3(4.4,0.025,4.4),"#80b8bf")
			for k in range(4):
				var px: float = x - 1.4 + k*0.9
				orb("LotusPetal",Vector3(px,0.09,z),Vector3(0.35,0.055,0.18),"#f1d5df")
	for x in [-9.0,9.0]:
		for z in [-9.0,9.0]:
			cylinder("CloudPillar",Vector3(x,2.1,z),0.38,4.2,"#e2e1d8",10)
			block("CarvedCapital",Vector3(x,4.25,z),Vector3(1.2,0.4,1.2),"#d4b98c")
			orb("FloatingLight",Vector3(x,5.2,z),Vector3(0.45,0.45,0.45),"#f8ead0")
	# Distant arches and floating islands; no copyrighted level geometry.
	for x in [-17.0,17.0]:
		block("CelestialArchPillar",Vector3(x,4,-18),Vector3(1.1,8,1.1),"#b9c7c8")
	block("CelestialArchLintel",Vector3(0,8,-18),Vector3(35,0.9,1.5),"#b9c7c8")
	for i in range(8):
		var x := -28.0 + i*8.0
		orb("FloatingCloud",Vector3(x,-1.2,-30),Vector3(6.0,1.0,3.0),"#e5e6e3")

func decorate_chapter(chapter: int) -> void:
	if chapter < 1: return
	if style == 3 and use_ravine_upgrade: return # The bridge kit supplies its banks/landmarks.
	var palette := ["#a36a48", "#6a8292", "#8c7358", "#526951", "#878b9c", "#684953", "#77716c", "#a4c9c4", "#c08c52"]
	var tint: String = palette[posmod(chapter - 1, palette.size())]
	# Keep the bridge travel lane clear; vary silhouettes along its banks.
	var bank := 7.0 if style == 3 else 6.0
	for side in [-1.0, 1.0]:
		for index in range(2 + chapter % 3):
			var point := Vector3(side * bank, 0, -7 + index * 4)
			match chapter % 3:
				0:
					block("ChapterPillar", point + Vector3.UP * 1.6, Vector3(0.6,3.2,0.6), tint, style != 3)
					block("ChapterLintel", point + Vector3.UP * 3.3, Vector3(2.4,0.2,0.8), tint)
				1:
					cylinder("ChapterLanternPost", point + Vector3.UP * 1.2, 0.12, 2.4, "#3c3028", 12)
					orb("ChapterLantern", point + Vector3.UP * 2.5, Vector3(0.4,0.6,0.4), tint)
				2:
					block("ChapterStone", point + Vector3.UP * 0.65, Vector3(1.0,1.3,1.5), tint, style != 3, Vector3(0,chapter * 13,0))
	if use_map_upgrade and is_instance_valid(map_visual):map_visual.call("decorate_chapter_legacy",self)
