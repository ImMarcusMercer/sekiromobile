extends Node3D

const KIT := preload("res://assets/environments/ravine_bridge/ravine_bridge.glb")
const SKY := preload("res://assets/environments/ravine_bridge/mountain_overcast.png")
const WOOD_AO := preload("res://assets/environments/ravine_bridge/textures/wood_planks_ao_1k.jpg")
const ROCK_AO := preload("res://assets/environments/ravine_bridge/textures/rock_face_03_ao_1k.jpg")
var geometry: Node3D
var environment: Environment

func _ready() -> void:
	name = "MountainTemplePass"
	geometry = KIT.instantiate(); geometry.name = "AuthoredBridgeKit"; add_child(geometry)
	var copies := {}
	for mesh in geometry.find_children("*","MeshInstance3D",true,false):
		for surface in range(mesh.mesh.get_surface_count()):
			var original: Material = mesh.get_active_material(surface)
			if not original is StandardMaterial3D: continue
			var key := original.get_instance_id()
			if not copies.has(key):
				var material := original.duplicate() as StandardMaterial3D
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if material.resource_name == "WeatheredTimber":
					material.albedo_color = Color(.64,.68,.68); material.normal_scale = .55
					material.ao_enabled = true; material.ao_texture = WOOD_AO; material.ao_light_affect = .45
				elif material.resource_name == "RavineStone":
					material.albedo_color = Color(.66,.78,.79); material.normal_scale = .75
					material.ao_enabled = true; material.ao_texture = ROCK_AO; material.ao_light_affect = .35
				elif material.resource_name == "MountainLayer0":
					material.albedo_color = Color(.28,.40,.43); material.normal_scale = .20
				elif material.resource_name == "MountainLayer1": material.albedo_color = Color("#647e87")
				elif material.resource_name == "MountainLayer2": material.albedo_color = Color("#82979e")
				elif material.resource_name == "AgedWarmPlaster": material.albedo_color = Color(.64,.62,.56)
				elif material.resource_name == "PineNeedles": material.albedo_color = Color(.20,.28,.23)
				copies[key] = material
			mesh.set_surface_override_material(surface,copies[key])
	build_wind_banners()
	GamePreferences.current().changed.connect(apply_quality)
	apply_quality()

func _exit_tree() -> void:
	# Release this map's sky while its WorldEnvironment still exists. It must
	# not linger in the Compatibility renderer during repeated arena reloads.
	if is_instance_valid(environment): environment.sky = null

func configure_lighting(world: WorldEnvironment, sun: DirectionalLight3D) -> void:
	if not is_inside_tree(): return
	if world == null: return
	environment = world.environment
	var sky := Sky.new(); sky.radiance_size = Sky.RADIANCE_SIZE_64
	var panorama := PanoramaSkyMaterial.new(); panorama.panorama = SKY
	sky.sky_material = panorama
	environment.sky = sky; environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#c4d0d2"); environment.ambient_light_energy = .64
	environment.fog_enabled = true; environment.fog_light_color = Color("#829ca6")
	environment.fog_light_energy = .7; environment.fog_density = .0035
	environment.fog_height = -8; environment.fog_height_density = .08
	environment.fog_sky_affect = .12
	if sun != null:
		sun.light_color = Color("#dce3e5"); sun.light_energy = 1.05
		sun.rotation_degrees = Vector3(-43,-28,0)

func build_wind_banners() -> void:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
void vertex(){float loose=1.0-UV.y;VERTEX.z+=sin(TIME*1.1+VERTEX.y*2.5)*.09*loose*loose;}
void fragment(){float wear=.84+.16*sin(UV.y*97.0+sin(UV.x*53.0));ALBEDO=vec3(.22,.10,.075)*wear;ROUGHNESS=.96;}
"""
	var material := ShaderMaterial.new(); material.shader = shader
	for side in [-1,1]:
		var banner := MeshInstance3D.new(); banner.name = "MediumWindBanner"
		var plane := PlaneMesh.new(); plane.orientation = PlaneMesh.FACE_Z; plane.size = Vector2(.65,2.0); plane.subdivide_depth = 5; plane.subdivide_width = 1
		banner.mesh = plane; banner.material_override = material
		banner.position = Vector3(side*2.8,2.5,-19.35); banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(banner)

func apply_quality() -> void:
	var preset: String = GamePreferences.current().data.get("graphics_preset","high")
	for node in find_children("*","MeshInstance3D",true,false):
		var id := str(node.name)
		node.visible = true
		if id.begins_with("Medium"): node.visible = preset != "low"
		elif id.begins_with("High"): node.visible = preset in ["high","custom"]
		var foreground := id.begins_with("Near")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if foreground and preset != "low" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
