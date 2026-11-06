class_name CharacterSurfaceQuality
extends RefCounted

static func light_reflections(environment: Environment) -> void:
	# The background stays art-directed. A small shared sky radiance map gives
	# steel/lacquer a real light-dark reflection and retains their PBR textures.
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color("#324b65")
	material.sky_horizon_color = Color("#c8d6e0")
	material.ground_bottom_color = Color("#151e25")
	material.ground_horizon_color = Color("#827970")
	sky.sky_material = material
	environment.sky = sky
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

