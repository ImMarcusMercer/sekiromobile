class_name CombatEffects
extends RefCounted

const SPARK = preload("res://assets/particles/PNG (Transparent)/trace_01.png")
const FLASH = preload("res://assets/particles/PNG (Transparent)/star_04.png")
const SLASH = preload("res://assets/particles/PNG (Transparent)/slash_01.png")
const BLOOD = preload("res://assets/particles/PNG (Transparent)/smoke_02.png")
const DUST = preload("res://assets/particles/PNG (Transparent)/smoke_02.png")

static func particle_material(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.no_depth_test = false
	return material

static func burst(parent: Node, point: Vector3, kind: String) -> void:
	if kind in ["HIT", "DEATHBLOW"]:
		blood(parent, point, kind == "DEATHBLOW")
		return
	var particles := CPUParticles3D.new()
	particles.name = "ClashParticles" if kind in ["DEFLECT", "BLOCK", "MIKIRI"] else "CombatParticles"
	particles.one_shot = true
	particles.emitting = false
	particles.amount = GraphicsQuality.particle_count(58 if kind == "DEFLECT" or kind == "MIKIRI" else 32)
	particles.lifetime = 0.48
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 165
	particles.angle_min = -180
	particles.angle_max = 180
	particles.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	particles.gravity = Vector3(0, -8, 0)
	particles.initial_velocity_min = 2.2
	particles.initial_velocity_max = 7.0 if kind in ["DEFLECT", "MIKIRI"] else 4.7
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 2.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.58)
	var spark_material := particle_material(SPARK)
	spark_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = spark_material
	particles.mesh = quad
	var ramp := Gradient.new()
	var tint := Color(2.8, 2.1, 1.1) if kind in ["DEFLECT", "BLOCK", "MIKIRI"] else Color("#e0dcc4")
	ramp.set_color(0, tint)
	ramp.set_color(1, Color(tint.r, tint.g * 0.5, tint.b * 0.25, 0))
	particles.color_ramp = ramp
	parent.add_child(particles)
	particles.global_position = point
	particles.emitting = true
	particles.get_tree().create_timer(0.65).timeout.connect(particles.queue_free)
	if kind in ["DEFLECT", "BLOCK", "MIKIRI"]:
		flash(parent, point, FLASH, tint, 1.5 if kind == "BLOCK" else 2.4, 0.20)
		flash(parent, point, FLASH, Color(2.5,2.5,2.5,0.95), 0.68, 0.085)
		# A second fine ember layer persists after the sharp white contact core.
		var embers := CPUParticles3D.new()
		embers.name = "ClashEmbers"
		embers.one_shot = true
		embers.emitting = false
		embers.amount = GraphicsQuality.particle_count(18)
		embers.lifetime = 0.60
		embers.explosiveness = 1.0
		embers.direction = Vector3.UP
		embers.spread = 170
		embers.gravity = Vector3(0,-5,0)
		embers.initial_velocity_min = 0.8
		embers.initial_velocity_max = 4.5
		embers.scale_amount_min = 0.2
		embers.scale_amount_max = 0.6
		var ember_mesh := QuadMesh.new()
		ember_mesh.size = Vector2(0.12,0.22)
		ember_mesh.material = particle_material(FLASH)
		embers.mesh = ember_mesh
		embers.color_ramp = ramp
		parent.add_child(embers)
		embers.global_position = point
		embers.emitting = true
		embers.get_tree().create_timer(0.8).timeout.connect(embers.queue_free)

static func blood(parent: Node, point: Vector3, finisher := false) -> void:
	var spray := CPUParticles3D.new()
	spray.name = "BloodSpray"
	spray.one_shot = true
	spray.emitting = false
	spray.amount = GraphicsQuality.particle_count(72 if finisher else 42)
	spray.lifetime = 0.65
	spray.explosiveness = 1.0
	spray.direction = Vector3.UP
	spray.spread = 145
	spray.gravity = Vector3(0, -12, 0)
	spray.initial_velocity_min = 1.4
	spray.initial_velocity_max = 5.8 if finisher else 4.3
	spray.scale_amount_min = 0.4
	spray.scale_amount_max = 1.5
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.11, 0.16)
	var mat := particle_material(BLOOD)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mesh.material = mat
	spray.mesh = mesh
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.70, 0.025, 0.035, 0.95))
	ramp.set_color(1, Color(0.16, 0.005, 0.01, 0))
	spray.color_ramp = ramp
	parent.add_child(spray, true)
	spray.global_position = point
	spray.emitting = true
	spray.get_tree().create_timer(0.95).timeout.connect(spray.queue_free)

static func weapon_glint(weapon: Node3D) -> void:
	if not is_instance_valid(weapon): return
	var sprite := flash(weapon, weapon.to_global(Vector3(0.20, 0.15, 0)), FLASH, Color(2.0, 2.0, 2.0), 1.25, 0.26)
	sprite.name = "PerilWeaponGlint"

static func flash(parent: Node, point: Vector3, texture: Texture2D, tint: Color, diameter: float, duration: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.modulate = tint
	sprite.pixel_size = diameter / texture.get_width()
	parent.add_child(sprite)
	sprite.global_position = point
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, duration)
	tween.parallel().tween_property(sprite, "scale", Vector3.ONE * 1.4, duration)
	tween.tween_callback(sprite.queue_free)
	return sprite

static func sword_sweep(parent: Node, point: Vector3, reverse: bool, thrust: bool) -> void:
	var sprite := Sprite3D.new()
	sprite.name = "SwordSweep"
	sprite.texture = SPARK if thrust else SLASH
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.modulate = Color(0.83, 0.93, 1.0, 0.58)
	sprite.pixel_size = 2.0 / sprite.texture.get_width()
	sprite.rotation.z = -0.6 if reverse else 0.6
	parent.add_child(sprite)
	sprite.global_position = point
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.16)
	tween.tween_callback(sprite.queue_free)

static func dash_dust(parent: Node, point: Vector3) -> void:
	flash(parent, point + Vector3.UP * 0.2, DUST, Color(0.7, 0.68, 0.6, 0.3), 0.8, 0.3)

static func lightning_strike(parent: Node, point: Vector3) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := Vector3(0,6,0)
	for segment in range(1,13):
		var next := Vector3(sin(segment*5.7)*0.24,6.0-float(segment)*0.5,cos(segment*4.1)*0.18)
		if segment == 12: next = Vector3.ZERO
		for edge in [Vector3.RIGHT*0.065,Vector3.BACK*0.065]:
			for vertex in [last-edge,last+edge,next+edge,last-edge,next+edge,next-edge]: surface.add_vertex(vertex)
		last = next
	var bolt := MeshInstance3D.new()
	bolt.name = "WhiteLightningTrail"
	bolt.mesh = surface.commit()
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.8,1.9,2.0,1)
	bolt.material_override = mat
	parent.add_child(bolt)
	bolt.global_position = point
	var tween := bolt.create_tween()
	tween.tween_property(mat,"albedo_color:a",0.0,0.24)
	tween.tween_callback(bolt.queue_free)
