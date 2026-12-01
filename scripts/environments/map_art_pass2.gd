extends Node3D

# Owner accepted the map visuals on 28 November 2026. Keep the switch for
# baseline QA/rollback; art still owns no collision, enemies or combat state.
static var preview_enabled := true
const ROOT := "res://assets/environments/map_pass2/"
const FOLIAGE := preload("res://scripts/environments/shaders/pass2_foliage.gdshader")
const GROUND := preload("res://scripts/environments/shaders/pass2_ground.gdshader")
const MOUNTAIN := preload("res://scripts/environments/shaders/pass2_mountain.gdshader")
const PLASTER := preload("res://scripts/environments/shaders/pass2_plaster.gdshader")
var adapter:Node3D
var level:="low"
var map_id:="reed_field"
var mesh_library:={}
var materials:={}
var batches:={}
var layout:={}
var rng:=RandomNumberGenerator.new()
var vegetation:=.35
var geometry_triangles:=0
var rendered_instances:=0
var static_surfaces:={}

static func requested() -> bool:
	return preview_enabled or "--map-art-pass2" in OS.get_cmdline_user_args()

func add(module:String,at:Vector3,scale_:Vector3=Vector3.ONE,heading:float=0.0,category:String="Architecture") -> void:
	var t:=Transform3D(Basis(Vector3.UP,heading).scaled(scale_),at)
	var cell:=Vector2i(floori(at.x/32),floori(at.z/32))
	var key:=module+"/"+str(cell)+"/"+category
	if not layout.has(key):layout[key]={"module":module,"category":category,"poses":[]}
	layout[key].poses.append(t)

func load_module(module:String,requested_level:String="") -> Array:
	var selected:=level if requested_level.is_empty() else requested_level
	var cache_key:=module+"/"+selected
	if mesh_library.has(cache_key):return mesh_library[cache_key]
	var variants:=[selected,"low"] # A missing detail variant must never increase cost.
	var path:=""
	for variant in variants:
		var candidate:String=ROOT+"modules/"+module+"_"+variant+".glb"
		if ResourceLoader.exists(candidate):path=candidate;break
	if path.is_empty():push_error("Missing Pass 2 module: "+module);return []
	var packed:=load(path) as PackedScene
	var source:=packed.instantiate() as Node3D
	var result:=[]
	for node in source.find_children("*","MeshInstance3D",true,false):
		var local:Transform3D=node.transform
		var parent:=node.get_parent()
		while parent!=source:
			local=(parent as Node3D).transform*local;parent=parent.get_parent()
		var mesh:Mesh=node.mesh
		var arrays:=mesh.surface_get_arrays(0)
		if arrays[Mesh.ARRAY_COLOR]==null or arrays[Mesh.ARRAY_COLOR].is_empty():
			var colors:=PackedColorArray();colors.resize(arrays[Mesh.ARRAY_VERTEX].size());colors.fill(Color.WHITE)
			arrays[Mesh.ARRAY_COLOR]=colors
			var colored:=ArrayMesh.new();colored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);mesh=colored
		result.append({"mesh":mesh,"transform":local,"material":material_for(node.mesh.surface_get_material(0)),"key":node.mesh.surface_get_material(0).resource_name})
	source.free();mesh_library[cache_key]=result
	return result

func material_for(original:Material) -> Material:
	var key:=original.resource_name
	if materials.has(key):return materials[key]
	var result:Material
	if key.begins_with("P2Foliage_"):
		var tag:=key.trim_prefix("P2Foliage_")
		var size:=256 if level=="low" else 512
		var mat:=ShaderMaterial.new();mat.shader=FOLIAGE
		mat.set_shader_parameter("leaf_map",load(ROOT+"textures/"+str(size)+"/"+tag+"_diff.png"))
		mat.set_shader_parameter("rough_map",load(ROOT+"textures/"+str(size)+"/"+tag+"_rough.png"))
		mat.set_shader_parameter("normal_map",load(ROOT+"textures/"+str(size)+"/"+tag+"_nor.png"))
		mat.set_shader_parameter("wind_strength",.11 if tag=="susuki" else .025)
		if tag=="susuki":mat.set_shader_parameter("tint",Color(.68,.66,.57))
		elif tag=="blossom":mat.set_shader_parameter("tint",Color(.66,.56,.61))
		result=mat
	elif key=="P2Ground":
		var mat:=ShaderMaterial.new();mat.shader=GROUND
		mat.set_shader_parameter("ground_diff",adapter.map_texture("earth","diff"))
		mat.set_shader_parameter("ground_normal",adapter.map_texture("earth","nor_gl"))
		mat.set_shader_parameter("rock_diff",adapter.map_texture("rock_face_03","diff"))
		mat.set_shader_parameter("muddy",map_id=="hunt_ground");result=mat
	elif key.begins_with("MountainLayer"):
		var mat:=ShaderMaterial.new();mat.shader=MOUNTAIN
		mat.set_shader_parameter("stone",adapter.map_texture("rock_face_03","diff"))
		mat.set_shader_parameter("tint",Color("#526154") if map_id=="reed_field" else Color("#414e4c"))
		mat.set_shader_parameter("haze",Color("#b5c5cf") if map_id=="celestial_court" else Color("#8fa6ad"));result=mat
	elif key=="P2Plaster":
		var mat:=ShaderMaterial.new();mat.shader=PLASTER;mat.set_shader_parameter("wood",adapter.map_texture("wood_planks","diff"));result=mat
	elif key in ["P2Stone","P2Bark","P2Gold","P2Thatch"]:
		var mat:=StandardMaterial3D.new()
		if key=="P2Gold":mat.albedo_color=Color("#95804c");mat.metallic=.65;mat.roughness=.64
		elif key in ["P2Bark","P2Thatch"]:
			var family:="bark" if key=="P2Bark" else "thatch"
			var path:=ROOT+"textures/"+str(adapter.texture_size)+"/"+family+"_"
			mat.albedo_texture=load(path+"diff.jpg");mat.normal_enabled=true;mat.normal_texture=load(path+"nor_gl.jpg");mat.normal_scale=.45
			mat.roughness_texture=load(path+"rough.jpg");mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
			mat.ao_enabled=true;mat.ao_texture=load(path+"ao.jpg")
		else:adapter.pbr(mat,"rock_face_03",Color("#a6ada1"))
		result=mat
	else:result=adapter.material_for(original)
	if result is StandardMaterial3D:result.vertex_color_use_as_albedo=true
	materials[key]=result
	return result

func build(host:Node3D) -> void:
	adapter=host;map_id=host.map_id;level=host.quality
	vegetation=float(GamePreferences.current().data.get("vegetation_density",.65))
	var preset:String=GamePreferences.current().data.get("graphics_preset","high")
	if GraphicsQuality.PRESETS.has(preset):vegetation=float(GraphicsQuality.PRESETS[preset].vegetation_density)
	rng.seed=41914
	add("mountain_rings",Vector3(0,-12 if map_id=="ember_rooftop" else -10 if map_id=="celestial_court" else 0,0),Vector3(3,1,1) if map_id=="ravine_bridge" else Vector3.ONE,0,"Landscape")
	match map_id:
		"reed_field","hunt_ground":field()
		"celestial_court":court()
		"ember_rooftop":rooftop()
		"echo_monastery":monastery()
		"ravine_bridge":bridge()
	for row in layout.values():
		var module:String=row.module
		var lod:=level
		if row.category=="Architecture":
			var distance_:float=(row.poses[0] as Transform3D).origin.length()
			if distance_>50:lod="low"
			elif level=="medium" and (distance_>40 or module=="covered_walk"):lod="low"
			elif distance_>26 and level=="high":lod="medium"
		for part in load_module(module,lod):
			if row.category=="Architecture":
				var center:Vector3=(row.poses[0] as Transform3D).origin
				var cell:=Vector2i(floori((center.x+48)/96),floori((center.z+48)/96))
				var key:String=part.key+str(cell)
				if not static_surfaces.has(key):
					var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
					static_surfaces[key]={"surface":surface,"material":part.material}
				for pose_ in row.poses:
					static_surfaces[key].surface.append_from(part.mesh,0,pose_*part.transform)
					geometry_triangles+=int(part.mesh.get_faces().size()/3);rendered_instances+=1
				continue
			var node:=MultiMeshInstance3D.new();var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=part.mesh;mm.instance_count=row.poses.size()
			for index in range(mm.instance_count):
				mm.set_instance_transform(index,row.poses[index]*part.transform)
				var shade:=.90+float(index%7)*.025
				mm.set_instance_color(index,Color(shade,shade,shade,1))
			node.multimesh=mm;node.material_override=part.material
			node.name=str(row.category)+"_"+module
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if row.category=="Architecture" and level!="low" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end=150 if row.category=="Vegetation" else 400
			add_child(node)
			geometry_triangles+=int(mm.mesh.get_faces().size()/3)*mm.instance_count
			rendered_instances+=mm.instance_count
	for key in static_surfaces:
		var mesh:=MeshInstance3D.new();mesh.name="ArchitectureBatch_"+key
		mesh.mesh=static_surfaces[key].surface.commit();mesh.material_override=static_surfaces[key].material
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if level=="low" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mesh.visibility_range_end=400;add_child(mesh)
	static_surfaces.clear()
	set_meta("triangles",geometry_triangles);set_meta("material_batches",get_child_count());set_meta("instances",rendered_instances)

func forest(count:int,radius:float,theme:String="pine",base:float=0.0) -> void:
	for index in range(roundi(count*vegetation)):
		var angle:=rng.randf_range(0,TAU);var radius_:=rng.randf_range(radius,radius+16)
		var at:=Vector3(cos(angle)*radius_,base,sin(angle)*radius_)
		var scale_:=rng.randf_range(.7,1.45)
		var module:=theme
		if theme=="mixed":module="pine" if index%3 else "maple"
		add(module,at,Vector3.ONE*scale_,rng.randf_range(0,TAU),"Vegetation")

func field() -> void:
	add("terrain",Vector3.ZERO,Vector3.ONE,0,"Landscape")
	add("terrain",Vector3(0,-6,0),Vector3(4,.2,4),0,"Landscape")
	var hunt:=map_id=="hunt_ground"
	forest(75 if hunt else 48,29,"mixed" if hunt else "pine")
	for index in range(roundi((1500 if hunt else 2500)*vegetation)):
		var x:=rng.randf_range(-34,34);var z:=rng.randf_range(-34,34)
		var radius:=Vector2(x,z).length()
		if radius<7 or absf(x+sin(z*.1)*1.5)<1.8:continue
		var cluster:=sin(x*.22+sin(z*.3))*.5+.5
		if cluster<.3:continue
		var h:=rng.randf_range(.60,1.25) if radius>15 else rng.randf_range(.12,.26)
		if hunt:h*=.65
		add("susuki",Vector3(x,0,z),Vector3(rng.randf_range(.7,1.2),h,1),rng.randf_range(0,PI),"Vegetation")
	add("shrine_hall",Vector3(-7,0,-36),Vector3.ONE*.72)
	add("ruined_house" if hunt else "village_house",Vector3(22,0,-30),Vector3.ONE*.75,.25)
	add("ruined_house" if hunt else "village_house",Vector3(-27,0,25),Vector3.ONE*.85,-.4)
	if level!="low":add("ruined_house" if hunt else "village_house",Vector3(32,0,31),Vector3.ONE*.8,PI)
	for at in [Vector3(-23,0,-23),Vector3(23,0,23)]:add("bamboo",at,Vector3.ONE,0,"Vegetation")
	if hunt:
		for index in range(5):
			add("broken_fence",Vector3(-27+index*4,0,-25),Vector3.ONE,.20)

func court() -> void:
	# One unmistakable sacred landmark, beyond the protected combat boundary.
	add("sacred_tree",Vector3(0,-.1,-32),Vector3.ONE*1.95,0,"Vegetation")
	add("shrine_hall",Vector3(0,-.1,-48),Vector3.ONE*1.55)
	for side in [-1,1]:
		add("temple_hall",Vector3(side*31,-.1,-14),Vector3.ONE,side*PI*.5)
		add("blossom",Vector3(side*19,0,-18),Vector3.ONE*1.35,0,"Vegetation")
		add("blossom",Vector3(side*20,0,20),Vector3.ONE*1.2,0,"Vegetation")
		if level!="low":add("covered_walk",Vector3(side*29,0,6),Vector3(1.8,1,1),PI*.5)
	for side in [-1,1]:
		for end in [-1,1]:add("island",Vector3(side*20,-.1,end*20),Vector3(.65,.7,.65),0,"Landscape")
	add("island",Vector3(0,0,0),Vector3(1.4,1,1.4),0,"Landscape")
	add("island",Vector3(0,-.1,-35),Vector3(1.8,1.2,1.8),0,"Landscape")
	for side in [-1,1]:add("island",Vector3(side*31,-.1,-14),Vector3.ONE,0,"Landscape")

func rooftop() -> void:
	# Fortress mass below the live deck, no architectural collision is introduced.
	add("island",Vector3(0,-12.3,0),Vector3(1.5,1.2,1.5),0,"Landscape")
	add("castle_keep",Vector3(0,-12.3,0),Vector3(2.1,1.4,2.1))
	for side in [-1,1]:
		add("castle_keep",Vector3(side*28,-5,-31),Vector3(1.4,1.4,1.4),side*.22)
		add("temple_hall",Vector3(side*29,-1,26),Vector3.ONE*.95,PI)
		if level!="low":add("covered_walk",Vector3(side*19,-6,0),Vector3(1,1,2.5),PI*.5)
	for index in range(5 if level=="low" else 8):
		var a:=index*TAU/8
		add("village_house",Vector3(cos(a)*64,-22,sin(a)*64),Vector3.ONE*rng.randf_range(.75,1.1),a)
	add("terrain",Vector3(0,-22.05,0),Vector3(2,.1,2),0,"Landscape")
	forest(18,54,"pine",-20)

func monastery() -> void:
	add("terrain",Vector3(0,-.14,0),Vector3.ONE,0,"Landscape")
	add("shrine_hall",Vector3(0,0,-30),Vector3.ONE*1.65)
	for side in [-1,1]:
		add("temple_hall",Vector3(side*25,0,3),Vector3.ONE*1.2,side*PI*.5)
		add("maple",Vector3(side*20,0,-20),Vector3.ONE*1.3,0,"Vegetation")
		add("maple",Vector3(side*19,0,22),Vector3.ONE,0,"Vegetation")
		for index in range(2 if level=="low" else 3):add("covered_walk",Vector3(side*20,0,-14+index*5),Vector3(1,1,1),PI*.5)
	forest(38,34,"mixed")

func bridge() -> void:
	add("gorge",Vector3.ZERO,Vector3.ONE,0,"Landscape")
	add("terrain",Vector3(0,-64,0),Vector3(4,.1,3),0,"Landscape")
	add("temple_hall",Vector3(0,0,-40),Vector3.ONE*1.35)
	add("village_house",Vector3(-17,0,-29),Vector3.ONE*.85,-.3)
	add("village_house",Vector3(17,0,32),Vector3.ONE*.9,PI)
	if level!="low":add("shrine_hall",Vector3(-16,0,51),Vector3.ONE,PI)
	for side in [-1,1]:
		for end in [-1,1]:
			add("maple",Vector3(side*14,0,end*24),Vector3.ONE*1.5,0,"Vegetation")
			add("pine",Vector3(side*24,0,end*38),Vector3.ONE*1.8,0,"Vegetation")
	for index in range(roundi(55*vegetation)):
		var side:float=-1 if index%2 else 1
		add("pine",Vector3(rng.randf_range(-90,90),0,side*rng.randf_range(23,65)),Vector3.ONE*rng.randf_range(.8,1.8),rng.randf_range(0,TAU),"Vegetation")

func lighting() -> void:
	if adapter.environment==null:return
	var env:Environment=adapter.environment
	var warm:=map_id in ["ember_rooftop","reed_field","ravine_bridge"]
	var sky:=Sky.new();sky.radiance_size=Sky.RADIANCE_SIZE_64
	var panorama:=PanoramaSkyMaterial.new();panorama.panorama=load(ROOT+"textures/"+str(adapter.texture_size)+"/sky_puresky.jpg")
	sky.sky_material=panorama;env.sky=sky;env.background_mode=Environment.BG_SKY
	env.ambient_light_color=Color("#9aaebc");env.ambient_light_energy=.42 if warm else .49
	env.fog_light_color=Color("#afbec2");env.fog_density=.0013
	if adapter.sunlight!=null:
		adapter.sunlight.light_color=Color("#ffe0b8") if warm else Color("#e1e9ef")
		adapter.sunlight.light_energy=1.5 if warm else 1.22
		adapter.sunlight.rotation_degrees=Vector3(-34,-33,0) if warm else Vector3(-43,-24,0)
