extends Node3D

var mist: MeshInstance3D
var dust: CPUParticles3D

func _ready() -> void:
	name = "CinematicStudio"
	mist = MeshInstance3D.new(); mist.name = "BackgroundMist"
	var quad := QuadMesh.new(); quad.size = Vector2(9,5)
	mist.mesh = quad; mist.position = Vector3(1.08,1.7,-2.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/ui/themes/menu_mist.gdshader")
	mist.material_override = material; mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	dust = CPUParticles3D.new(); dust.name = "StudioDust"; dust.amount = 14; dust.lifetime = 9
	dust.position = Vector3(1.08,1.7,-.9); dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(2.4,1.5,.25); dust.direction = Vector3(.2,1,0); dust.spread = 25
	dust.gravity = Vector3.ZERO; dust.initial_velocity_min = .025; dust.initial_velocity_max = .065
	dust.color = Color(.62,.68,.70,.34)
	var speck := QuadMesh.new(); speck.size = Vector2(.012,.012)
	speck.material = CombatEffects.particle_material(CombatEffects.FLASH); dust.mesh = speck
	add_child(dust)
	configure(false)

func configure(enabled: bool) -> void:
	visible = enabled
	if not is_instance_valid(mist): return
	var preferences := GamePreferences.current().data
	var low: bool = float(preferences.render_scale) <= .75
	var motion: bool = not bool(preferences.reduced_motion)
	mist.material_override.set_shader_parameter("motion",1.0 if motion and not low else 0.0)
	mist.material_override.set_shader_parameter("strength",.65 if low else 1.0)
	dust.emitting = enabled and not low and motion and float(preferences.particle_density) > .5
