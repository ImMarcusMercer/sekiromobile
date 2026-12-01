class_name CombatContactPool
extends Node3D

# Presentation only. Fixed twelve reusable slots, shared geometry and no lights
# or timer allocations per impact. Shader motion works in GL Compatibility.
const CAPACITY := 12
const SPARK_SHADER = preload("res://assets/shaders/contact_sparks.gdshader")
const FLASH_SHADER = preload("res://assets/shaders/contact_flash.gdshader")
var slots: Array[Dictionary] = []
var meshes := {}

static func emit_contact(parent: Node, point: Vector3, kind: String, direction := Vector3.UP) -> void:
	var pool := parent.get_node_or_null("CombatContactPool") as CombatContactPool
	if pool == null:
		pool = CombatContactPool.new(); pool.name = "CombatContactPool"; parent.add_child(pool)
	pool.emit_at(point,kind,direction)

func spark_mesh(count: int) -> ArrayMesh:
	if meshes.has(count): return meshes[count]
	var surface := SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(count):
		var azimuth := float(i)*2.399963
		var speed := 1.8+fmod(float(i)*1.37,3.3)
		var velocity := Vector3(cos(azimuth)*speed,1.1+fmod(i*.71,3.1),sin(azimuth)*speed*.5)
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			surface.set_uv(uv); surface.set_color(Color(fmod(i*.37,1),0,0,fmod(i*.27,1))); surface.add_vertex(velocity)
	var mesh_ := surface.commit(); meshes[count] = mesh_; return mesh_

func emit_at(point: Vector3, kind: String, direction: Vector3) -> void:
	var slot: Dictionary = {}
	for candidate in slots:
		if candidate.age >= .6: slot = candidate; break
	if slot.is_empty() and slots.size() < CAPACITY:
		var pivot := Node3D.new(); add_child(pivot)
		var sparks := MeshInstance3D.new(); pivot.add_child(sparks)
		var spark_material := ShaderMaterial.new(); spark_material.shader = SPARK_SHADER; sparks.material_override = spark_material
		sparks.custom_aabb = AABB(Vector3(-5,-3,-5),Vector3(10,9,10)); sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glint := MeshInstance3D.new(); glint.mesh = QuadMesh.new(); pivot.add_child(glint)
		var flash_material := ShaderMaterial.new(); flash_material.shader = FLASH_SHADER; glint.material_override = flash_material
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot = {"pivot":pivot,"sparks":sparks,"glint":glint,"spark_material":spark_material,"flash_material":flash_material,"age":1.0}
		slots.append(slot)
	if slot.is_empty(): slot = slots.reduce(func(a,b):return a if a.age > b.age else b)
	var deflect := kind in ["DEFLECT","MIKIRI","STOMP"]
	var count := GraphicsQuality.particle_count(24 if deflect else 9)
	slot.sparks.mesh = spark_mesh(count)
	slot.age = 0.0; slot.pivot.show(); slot.pivot.global_position = point
	var normal := direction.normalized() if direction.length_squared() > .001 else Vector3.UP
	slot.pivot.basis = Basis(Quaternion(Vector3.UP,normal))
	slot.pivot.scale = Vector3.ONE*(1.0 if deflect else .60)
	slot.glint.scale = Vector3.ONE*(1.05 if deflect else .42)
	for mat: ShaderMaterial in [slot.spark_material,slot.flash_material]:
		mat.set_shader_parameter("age",0.0); mat.set_shader_parameter("strength",1.25 if deflect else .65)
	set_meta("last_contact",point); set_meta("last_kind",kind)

func _process(delta: float) -> void:
	for slot in slots:
		if slot.age >= .6: continue
		slot.age += delta
		for mat: ShaderMaterial in [slot.spark_material,slot.flash_material]: mat.set_shader_parameter("age",slot.age)
		if slot.age >= .6: slot.pivot.hide()
