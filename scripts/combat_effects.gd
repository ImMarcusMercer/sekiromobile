class_name CombatEffects
extends RefCounted

# Opt-in headless evaluation: omit decorative allocations, retain all gameplay
# projectile meshes/controllers. Normal games and movie captures leave false.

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
	if Engine.get_meta("combat_evaluation",false): return
	if kind in ["DEFLECT","BLOCK","MIKIRI"]:
		CombatContactPool.emit_contact(parent,point,kind)
		return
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
	if Engine.get_meta("combat_evaluation",false): return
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
	if Engine.get_meta("combat_evaluation",false): return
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

static func rising_draw(parent: Node, point: Vector3, facing: Basis) -> void:
	CombatStroke.spawn(parent,point,facing,0,1.55,true,-.35,.24)

static func crescent(radius: float, vertical: bool, color: Color, segments: int, arc := PI*.70) -> MeshInstance3D:
	var cut := MeshInstance3D.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		for corner in [[i,0],[i+1,0],[i+1,1],[i,0],[i+1,1],[i,1]]:
			var t := float(corner[0])/segments
			var angle := lerpf(-arc,arc,t)
			var width := sin(t*PI)*.19+.005
			var r := radius*(1.0-width*float(corner[1]))
			var p := Vector3(sin(angle)*r,cos(angle)*r,0) if vertical else Vector3(sin(angle)*r,0,-cos(angle)*r)
			surface.set_uv(Vector2(t,float(corner[1])))
			surface.add_vertex(p)
	surface.generate_normals()
	cut.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	cut.material_override = mat
	cut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cut

static func crimson_draw(parent: Node, point: Vector3, facing: Basis, reverse: bool) -> void:
	CombatStroke.spawn(parent,point,facing,1,2.35,false,-.62 if reverse else .65,.40,3.0)
	# Directional soot and dust at the existing contact event, below the blade.
	flash(parent,point-Vector3.UP*1.2,DUST,Color(.20,.06,.08,.32),.85,.32)

static func wind_wake(parent: Node3D, index: int) -> Node3D:
	var wake := Node3D.new(); wake.name = "DragonFlashWindWake"; parent.add_child(wake)
	var detail := int(GamePreferences.current().data.get("effects_quality",2))
	for i in range(1 if detail==0 else 3):
		var front := CombatStroke.spawn(wake,Vector3.ZERO,Basis.IDENTITY,2,1.35+i*.10,true,0,1.40)
		front.position = Vector3(0,0,i*.12); front.rotation.z = PI*.5
		front.scale = Vector3(1.0,.72,1.0)
	# Travels exclusively with the existing authoritative projectile parent.
	return wake

static func diagonal_downstroke(parent: Node, point: Vector3, facing: Basis) -> void:
	CombatStroke.spawn(parent,point,facing,0,2.25,true,-.70,.24)

static func reference_boss_cut(actor: Fighter) -> void:
	# Contact-time presentation only: follow the steel, not a screen-sized sphere.
	var steel := actor.blade_segment()
	var center: Vector3 = (steel[0]+steel[1])*.5
	var polearm: bool = not actor.boss_strike_profile.is_empty() and actor.get_node_or_null("OathEquipment")!=null and actor.get_node("OathEquipment").mode=="polearm"
	var overhead := actor.attack_kind in ["overhead_cut","heavy"]
	var reverse := actor.attack_kind in ["light_reverse","rising_cut","retreat"]
	CombatStroke.spawn(actor.get_parent(),center,actor.visual.global_basis,0,1.35 if polearm else .8,overhead,-.18 if overhead else (.55 if reverse else -.55),.14)

static func reference_storm_charge(control: Node3D, duration: float) -> MeshInstance3D:
	# One small branched ribbon follows the animated weapon control. Presentation
	# only; BossMoveEffects retains its single original lane contact event.
	var surface := SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for branch in range(4):
		var last := Vector3(0,.25+branch*.18,0)
		for segment in range(1,7):
			var next := Vector3(sin(segment*4.7+branch)*(.04+branch*.025),last.y+.16,cos(segment*3.9+branch)*.05)
			var edge := Vector3.RIGHT*.014
			for vertex in [last-edge,last+edge,next+edge,last-edge,next+edge,next-edge]: surface.add_vertex(vertex)
			last = next
	var charge := MeshInstance3D.new(); charge.name = "StormWeaponCorona"; charge.mesh = surface.commit()
	charge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(.65,.87,1,.25); charge.material_override = mat; control.add_child(charge)
	var tween := charge.create_tween(); tween.tween_property(mat,"albedo_color:a",.95,duration*.85)
	tween.tween_interval(duration*.15); tween.tween_callback(charge.queue_free)
	return charge

static func oath_muzzle_flash(parent: Node, origin: Vector3, forward: Vector3) -> void:
	flash(parent,origin,FLASH,Color(1,.65,.18,.9),.25,.075)
	flash(parent,origin-forward*.08,DUST,Color(.6,.57,.5,.24),.28,.25)

static func lightning_link(parent: Node, from: Vector3, to: Vector3) -> void:
	var surface := SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := from
	for segment in range(1,17):
		var at := float(segment)/16
		var next := from.lerp(to,at)+Vector3(sin(segment*4.7),cos(segment*3.3),sin(segment*2.9))*.12*sin(at*PI)
		for edge in [Vector3.UP*.035,Vector3.RIGHT*.035]:
			for vertex in [last-edge,last+edge,next+edge,last-edge,next+edge,next-edge]: surface.add_vertex(vertex)
		last = next
	var bolt := MeshInstance3D.new(); bolt.mesh = surface.commit(); bolt.name = "ReturnedLightningArc"
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(.7,.9,1,1); bolt.material_override = mat; parent.add_child(bolt)
	bolt.top_level = true; bolt.global_transform = Transform3D.IDENTITY
	var tween := bolt.create_tween(); tween.tween_property(mat,"albedo_color:a",0,.28); tween.tween_callback(bolt.queue_free)

static func shockwave_release(parent: Node, point: Vector3, facing: Basis, index: int) -> void:
	flash(parent,point+Vector3.UP*.15,DUST,Color(.65,.75,.82,.45),1.3,.35)
	if index == 0: flash(parent,point+Vector3.UP*1.0,FLASH,Color(.9,.97,1,.65),.7,.16)
	var low: bool = GamePreferences.current().data.graphics_preset == "low"
	for i in range(1 if low else 3):
		var gust := crescent(.6+i*.18,false,Color(.8,.9,1,.32),12 if low else 24)
		parent.add_child(gust)
		gust.global_transform = Transform3D(facing.orthonormalized(),point+Vector3.UP*.06)
		var tween := gust.create_tween()
		tween.tween_property(gust,"global_position",point-facing.z.normalized()*1.8+Vector3.UP*.08,.30)
		tween.parallel().tween_property(gust,"scale",Vector3(1.6,1,1.6),.3)
		tween.parallel().tween_property(gust.material_override,"albedo_color:a",0.0,.30)
		tween.tween_callback(gust.queue_free)

static func sweep_cue(parent: Node3D, radius: float, duration: float, strike := false) -> void:
	var low: bool = GamePreferences.current().data.graphics_preset == "low"
	var cue := crescent(radius,false,Color(1,.55,.16,.58 if strike else .28),18 if low else 36,PI)
	cue.name = "SweepLowArc" if strike else "SweepWindupArc"
	parent.add_child(cue)
	cue.position.y = .14
	cue.scale = Vector3.ONE/parent.global_basis.get_scale()
	var tween := cue.create_tween()
	if not strike: tween.tween_property(cue.material_override,"albedo_color:a",.55,maxf(.1,duration-.12))
	tween.tween_property(cue.material_override,"albedo_color:a",0.0,.18 if strike else .12)
	tween.tween_callback(cue.queue_free)

static func flurry_cut(parent: Node, point: Vector3, index: int, facing := Basis.IDENTITY) -> void:
	CombatStroke.spawn(parent,point,facing,0,1.15,true,-.80 if index%2==0 else .65,.15)

static func ground_ring(parent: Node, point: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "HammerGroundWave"
	var torus := TorusMesh.new()
	torus.inner_radius = .94; torus.outer_radius = 1.0
	torus.rings = 48; torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.75,.65,.45,.65)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = point+Vector3.UP*.035
	ring.scale = Vector3(.25,.08,.25)
	var tween := ring.create_tween()
	tween.tween_property(ring,"scale",Vector3(radius,.08,radius),.30)
	tween.parallel().tween_property(mat,"albedo_color:a",0.0,.30)
	tween.tween_callback(ring.queue_free)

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
