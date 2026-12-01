extends Node3D

# Visual-only adapter. ArenaBuilder retains all collision and gameplay ownership.
var map_id := "ember_rooftop"
var geometry: Node3D
var atmosphere: Node3D
var environment: Environment
var sunlight: DirectionalLight3D
var quality := ""
var texture_size := 1024
var material_cache := {}
var chapter_geometry: Node3D
var chapter_arena: Node3D
var art_pass2:Node3D
var detail_signature:=""
const PASS2=preload("res://scripts/environments/map_art_pass2.gd")
const ROOT := "res://assets/environments/map_kit/"

func _ready() -> void:
	name="AuthoredMapVisual"
	GamePreferences.current().changed.connect(on_preferences_changed)
	apply_quality()

func on_preferences_changed() -> void:
	# Avoid rebuilding scenery during an active attack. Paused settings are safe;
	# otherwise the next arena instance takes the persisted environment choices.
	if get_tree().paused:apply_quality()

func _exit_tree() -> void:
	if is_instance_valid(environment):environment.sky=null

func configure_lighting(world: WorldEnvironment,sun: DirectionalLight3D) -> void:
	environment=world.environment;sunlight=sun
	update_lighting()

func map_texture(family: String,channel: String) -> Texture2D:
	return load(ROOT+str(texture_size)+"/"+family+"_"+channel+".jpg")

func pbr(material: StandardMaterial3D,family: String,tint: Color) -> void:
	material.albedo_color=tint
	material.albedo_texture=map_texture(family,"diff")
	material.normal_enabled=true;material.normal_texture=map_texture(family,"nor_gl")
	material.normal_scale=.40 if quality=="low" else .70
	material.roughness=1;material.roughness_texture=map_texture(family,"rough")
	material.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.ao_enabled=true;material.ao_texture=map_texture(family,"ao");material.ao_light_affect=.35

func material_for(original: Material) -> Material:
	var key: String=original.resource_name
	if material_cache.has(key):return material_cache[key]
	if PASS2.requested() and key=="AgedWarmPlaster":
		var weathered:=ShaderMaterial.new();weathered.shader=preload("res://scripts/environments/shaders/pass2_plaster.gdshader")
		weathered.set_shader_parameter("wood",map_texture("wood_planks","diff"));material_cache[key]=weathered;return weathered
	if PASS2.requested() and key in ["RiverWater","Waterfall"]:
		var flowing:=ShaderMaterial.new();flowing.shader=preload("res://scripts/environments/shaders/pass2_water.gdshader")
		flowing.set_shader_parameter("ripple",load("res://assets/environments/map_pass2/textures/"+str(texture_size)+"/water_nor.jpg"))
		flowing.set_shader_parameter("cascade",key=="Waterfall");material_cache[key]=flowing;return flowing
	var mat:=original.duplicate() as StandardMaterial3D
	if mat==null:return original
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match key:
		"WeatheredTimber":pbr(mat,"wood_planks",Color(.67,.58,.46))
		"FadedLacquer":pbr(mat,"wood_planks",Color(.55,.20,.12))
		"RavineStone":pbr(mat,"rock_face_03",Color(.58,.67,.67))
		"CourtStone":pbr(mat,"rock_face_03",Color(.76,.75,.66))
		"SacredPaleStone":pbr(mat,"rock_face_03",Color(.92,.98,.94))
		"EarthAndGrass":pbr(mat,"earth",Color(.88,.91,.78))
		"CharcoalRoofTile":pbr(mat,"ceramic",Color(.58,.65,.68))
		"WarmTileVariation":pbr(mat,"ceramic",Color(.78,.70,.61))
		"AgedWarmPlaster":mat.albedo_color=Color("#a1967c")
		"PineNeedles":mat.albedo_color=Color("#243c30")
		"MountainLayer0":mat.albedo_color=Color("#3e5964")
		"MountainLayer1":mat.albedo_color=Color("#526f80")
		"MountainLayer2":mat.albedo_color=Color("#8199a7")
		"ReedGold":
			var wind:=ShaderMaterial.new();var shader:=Shader.new()
			shader.code="""shader_type spatial;
render_mode cull_disabled;
varying float height;
void vertex(){height=VERTEX.y;float bend=max(0.0,VERTEX.y);VERTEX.x+=sin(TIME*1.2+VERTEX.z*.35+VERTEX.x*.1)*bend*bend*.08;}
void fragment(){ALBEDO=mix(vec3(.24,.30,.12),vec3(.57,.49,.28),clamp(height*.4,0.0,1.0));ROUGHNESS=.95;}
"""
			wind.shader=shader;material_cache[key]=wind;return wind
		"RiverWater","Waterfall":
			var water:=ShaderMaterial.new();var shader:=Shader.new()
			shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform bool cascade=false;
varying vec3 location;
void vertex(){location=VERTEX;}
void fragment(){float wave=sin(location.x*4.0+location.z*.7+TIME*1.8)*.5+.5;ALBEDO=cascade?mix(vec3(.30,.48,.50),vec3(.64,.76,.74),wave):mix(vec3(.045,.17,.19),vec3(.15,.29,.30),wave*.35);ROUGHNESS=cascade?.7:.35;}
"""
			water.shader=shader;water.set_shader_parameter("cascade",key=="Waterfall");material_cache[key]=water;return water
	# Interior faces and ragged landscape surfaces must not disappear below deck.
	if key.begins_with("Mountain") or key=="PineNeedles":mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	material_cache[key]=mat;return mat

func apply_quality() -> void:
	var next:=GraphicsQuality.environment_level()
	var signature:=str([next,PASS2.requested(),GamePreferences.current().data.get("vegetation_density",.65),GamePreferences.current().data.get("effects_quality",1)])
	if detail_signature==signature and geometry!=null:
		build_atmosphere()
		return
	detail_signature=signature
	quality=next;texture_size=512 if quality=="low" else 1024
	if is_instance_valid(geometry):remove_child(geometry);geometry.queue_free()
	if is_instance_valid(art_pass2):remove_child(art_pass2);art_pass2.queue_free()
	material_cache.clear()
	# Only preserve the near-deck and structural layer in the review pass; large
	# old scenery meshes are removed, not hidden beneath the replacement terrain.
	var selected:="low" if PASS2.requested() else quality
	var path:=ROOT+map_id+"_"+selected+".glb"
	if not ResourceLoader.exists(path):path=ROOT+map_id+"_low.glb"
	if PASS2.requested() and map_id in ["reed_field","hunt_ground"]:
		# These layouts have a replacement terrain and landmarks; their old Near
		# bucket contains only redundant roofed lanterns and decorative scars.
		geometry=Node3D.new()
	else:
		var packed:PackedScene=load(path)
		geometry=packed.instantiate()
	geometry.name="AuthoredGeometry";add_child(geometry)
	if PASS2.requested():
		for mesh in geometry.find_children("*","MeshInstance3D",true,false):
			var id:=str(mesh.name)
			if (not id.begins_with("Near") and not (map_id=="ravine_bridge" and ("RiverWater" in id or "Waterfall" in id))) or (map_id=="celestial_court" and id=="Near_CharcoalRoofTile"):
				mesh.get_parent().remove_child(mesh);mesh.queue_free()
			elif map_id=="ravine_bridge" and ("RiverWater" in id or "Waterfall" in id):
				mesh.rotation.y=PI*.5
				if "Waterfall" in id:mesh.position.z+=7
	bind_materials(geometry)
	if PASS2.requested():
		art_pass2=PASS2.new();art_pass2.name="ProductionArtPass2";add_child(art_pass2);art_pass2.build(self)
	if is_instance_valid(chapter_arena):decorate_chapter_legacy(chapter_arena)
	build_atmosphere();update_lighting()

func bind_materials(group: Node3D) -> void:
	for node in group.find_children("*","MeshInstance3D",true,false):
		for surface in range(node.mesh.get_surface_count()):node.set_surface_override_material(surface,material_for(node.get_active_material(surface)))
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if str(node.name).begins_with("Near") and quality!="low" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func decorate_chapter_legacy(arena: Node3D) -> void:
	chapter_arena=arena
	if is_instance_valid(chapter_geometry):remove_child(chapter_geometry);chapter_geometry.queue_free()
	chapter_geometry=Node3D.new();chapter_geometry.name="ChapterLandmarks";add_child(chapter_geometry)
	for node in arena.get_children():
		var id:=str(node.get_meta("arena_part",node.name))
		var family:="chapter_pier" if id.begins_with("ChapterPillar") else "chapter_lantern" if id.begins_with("ChapterLanternPost") else ""
		if not family.is_empty():
			node.hide()
			if is_instance_valid(art_pass2):
				var container:=Node3D.new();chapter_geometry.add_child(container)
				container.position=node.position-Vector3.UP*(1.6 if family=="chapter_pier" else 1.2)
				if family=="chapter_pier":container.scale=Vector3(.6/1.16,1,.6/1.16)
				for part in art_pass2.load_module("waystone" if family=="chapter_pier" else "lantern"):
					var mesh:=MeshInstance3D.new();mesh.mesh=part.mesh;mesh.transform=part.transform;mesh.material_override=part.material;container.add_child(mesh)
				continue
			var packed:PackedScene=load(ROOT+family+"_"+quality+".glb")
			var prop:Node3D=packed.instantiate();chapter_geometry.add_child(prop)
			prop.position=node.position-Vector3.UP*(1.6 if family=="chapter_pier" else 1.2)
			bind_materials(prop)
		elif id.begins_with("ChapterLantern"):node.hide()
		elif id.begins_with("ChapterStone") or id.begins_with("ChapterLintel"):
			if id.begins_with("ChapterStone") and is_instance_valid(art_pass2):
				for old_mesh in node.find_children("*","MeshInstance3D",true,false):old_mesh.hide()
				var pedestal:=Node3D.new();chapter_geometry.add_child(pedestal)
				pedestal.transform=node.transform;pedestal.position.y-=.65;pedestal.scale=Vector3(1,1.3,1.5)
				for part in art_pass2.load_module("pedestal"):
					var mesh:=MeshInstance3D.new();mesh.mesh=part.mesh;mesh.transform=part.transform;mesh.material_override=part.material;pedestal.add_child(mesh)
				continue
			var mat:=StandardMaterial3D.new();pbr(mat,"rock_face_03" if id.begins_with("ChapterStone") else "wood_planks",Color(.60,.64,.59))
			for mesh in node.find_children("*","MeshInstance3D",true,false):mesh.material_override=mat
	if is_instance_valid(art_pass2):batch_chapter_geometry()

func batch_chapter_geometry() -> void:
	var groups:={}
	for mesh in chapter_geometry.find_children("*","MeshInstance3D",true,false):
		var key:=str(mesh.mesh.get_rid())+str(mesh.material_override.get_instance_id())
		if not groups.has(key):groups[key]={"mesh":mesh.mesh,"material":mesh.material_override,"poses":[]}
		groups[key].poses.append(chapter_geometry.global_transform.affine_inverse()*mesh.global_transform)
		mesh.get_parent().remove_child(mesh);mesh.queue_free()
	for group in groups.values():
		var instances:=MultiMesh.new();instances.transform_format=MultiMesh.TRANSFORM_3D
		instances.mesh=group.mesh;instances.instance_count=group.poses.size()
		for index in range(instances.instance_count):instances.set_instance_transform(index,group.poses[index])
		var node:=MultiMeshInstance3D.new();node.name="ChapterPropBatch";node.multimesh=instances;node.material_override=group.material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if quality=="low" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		chapter_geometry.add_child(node)

func update_lighting() -> void:
	if environment==null:return
	if is_instance_valid(art_pass2):
		art_pass2.lighting()
		return
	var warm:=map_id in ["ember_rooftop","reed_field","ravine_bridge"]
	var sky:=Sky.new();sky.radiance_size=Sky.RADIANCE_SIZE_64
	var panorama:=PanoramaSkyMaterial.new();panorama.panorama=load(ROOT+str(texture_size)+"/sky_"+("warm" if warm else "cool")+".jpg")
	sky.sky_material=panorama;environment.sky=sky;environment.background_mode=Environment.BG_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#9db6cb");environment.ambient_light_energy=.48 if warm else .57
	environment.fog_enabled=true;environment.fog_light_color=Color("#8ba4b1")
	environment.fog_light_energy=.65;environment.fog_density=.0018
	environment.fog_height=-45 if map_id=="ravine_bridge" else -5
	environment.fog_height_density=.012;environment.fog_sky_affect=.08
	if sunlight!=null:
		sunlight.light_color=Color("#ffdab0") if warm else Color("#e7e4d4")
		sunlight.light_energy=1.35 if warm else 1.12
		sunlight.rotation_degrees=Vector3(-36,-38,0) if warm else Vector3(-48,-25,0)
		sunlight.directional_shadow_max_distance=28
	if is_instance_valid(art_pass2):art_pass2.lighting()

func build_atmosphere() -> void:
	if is_instance_valid(atmosphere):remove_child(atmosphere);atmosphere.queue_free()
	atmosphere=Node3D.new();atmosphere.name="ScenicAtmosphere";add_child(atmosphere)
	# Compatibility height fog plus locally bounded soft ribbons below the bridge.
	if map_id=="ravine_bridge" or map_id=="celestial_court":
		var shader:=Shader.new()
		shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float opacity=.1;
void fragment(){vec2 edge=sin(UV*3.14159265);float ripple=.7+.3*sin(UV.x*18.0+UV.y*11.0+TIME*.06);ALBEDO=vec3(.55,.66,.71);ALPHA=edge.x*edge.y*opacity*ripple;}
"""
		var effects:=clampi(int(GamePreferences.current().data.get("effects_quality",1)),0,2)
		var count:=1+effects
		for index in range(count):
			var fog:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(58+index*22,130+index*30)
			fog.mesh=plane;var mat:=ShaderMaterial.new();mat.shader=shader;mat.set_shader_parameter("opacity",.10+index*.025);fog.material_override=mat
			fog.position=Vector3(index*3,-17-index*13 if map_id=="ravine_bridge" else -8-index*6,-16-index*15)
			if PASS2.requested() and map_id=="ravine_bridge":fog.rotation.y=PI*.5
			fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;atmosphere.add_child(fog)
		if PASS2.requested() and map_id=="ravine_bridge":
			for side in [-1,1]:
				for layer in range(count):
					var veil:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(58,90)
					veil.mesh=quad;veil.rotation.y=PI*.5;veil.position=Vector3(side*(120+layer*28),-30,0)
					var mat:=ShaderMaterial.new();mat.shader=shader;mat.set_shader_parameter("opacity",.38)
					veil.material_override=mat;veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;atmosphere.add_child(veil)
	# Tiny opaque drift motes: bounded instancing, no full-screen particle sheets.
	var motes:=MultiMeshInstance3D.new();motes.name="WindDebris"
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	var quad:=PrismMesh.new();quad.size=Vector3(.028,.015,.055);mm.mesh=quad
	mm.instance_count=mini(4 if quality=="low" else 12 if quality=="medium" else 24,GraphicsQuality.particle_count(24))
	var rng:=RandomNumberGenerator.new();rng.seed=194
	for index in range(mm.instance_count):mm.set_instance_transform(index,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-20,20),rng.randf_range(1,5),rng.randf_range(-24,24))))
	var shader:=Shader.new();shader.code="""shader_type spatial;
void vertex(){VERTEX.x+=sin(TIME*.6+float(INSTANCE_ID))*.7;VERTEX.y+=sin(TIME*.8+float(INSTANCE_ID))*.3;}
void fragment(){ALBEDO=vec3(.37,.30,.16);ROUGHNESS=1.0;}
"""
	var mat:=ShaderMaterial.new();mat.shader=shader;motes.multimesh=mm;motes.material_override=mat;motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;atmosphere.add_child(motes)
