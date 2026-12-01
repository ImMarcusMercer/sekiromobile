class_name CombatStroke
extends Node3D

# Tapered, irregular mesh effects. Existing Fighter/effect events own damage.
# Every effect is short lived and bounded; Low retains the same core silhouette.
const SHADER = preload("res://assets/shaders/combat_energy.gdshader")
static var geometry := {}
var age := 0.0
var duration := .40
var drift := Vector3.ZERO
var surfaces: Array[ShaderMaterial] = []

static func arc_mesh(radius: float, vertical: bool, width: float, segments: int, arc: float, diagonal := false) -> ArrayMesh:
	var key := str([radius,vertical,width,segments,arc,diagonal])
	if geometry.has(key): return geometry[key]
	var surface := SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		for uv in [Vector2(i,0),Vector2(i+1,0),Vector2(i+1,1),Vector2(i,0),Vector2(i+1,1),Vector2(i,1)]:
			var u: float = uv.x/segments
			var angle := lerpf(-arc,arc,u)
			var r: float = radius-uv.y*width*(.25+.75*sin(u*PI))
			var p := Vector3(sin(angle)*r,cos(angle)*r,0) if vertical else Vector3(sin(angle)*r,0,-cos(angle)*r)
			if vertical and diagonal:
				angle = lerpf(-PI*.65,PI*.35,u)
				p = Vector3(cos(angle)*r,sin(angle)*r,0)
			p += Vector3(0,0,.035*sin(u*31)) if vertical else Vector3(0,.035*sin(u*31),0)
			surface.set_uv(Vector2(u,uv.y)); surface.add_vertex(p)
	geometry[key] = surface.commit(); return geometry[key]

static func spawn(parent: Node, point: Vector3, facing: Basis, mode: int, radius: float, vertical: bool, tilt: float, life: float, advance := 0.0) -> CombatStroke:
	var stroke := CombatStroke.new(); parent.add_child(stroke)
	stroke.name = ["TemperedSteelCut","MortalDrawInkFront","DragonPressureFront"][mode]
	stroke.global_transform = Transform3D(facing.orthonormalized()*Basis(Vector3.FORWARD,tilt),point)
	stroke.duration = life; stroke.drift = -facing.z.normalized()*advance/life
	var detail := int(GamePreferences.current().data.get("effects_quality",2))
	var count := 1 if detail == 0 else 2
	for i in range(count):
		var mesh_ := MeshInstance3D.new(); stroke.add_child(mesh_)
		mesh_.mesh = arc_mesh(radius+float(i)*.05,vertical,.70 if mode==1 else .42,12 if detail==0 else 28,PI*.44 if mode==1 else PI*.67,mode!=2)
		var mat := ShaderMaterial.new(); mat.shader = SHADER
		mat.set_shader_parameter("mode",float(mode)); mat.set_shader_parameter("life",life); mat.set_shader_parameter("phase",float(i)*2.1)
		mesh_.material_override = mat; stroke.surfaces.append(mat)
		mesh_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i>0: mesh_.position = Vector3(0,-.075 if not vertical else 0,.075 if vertical else 0)
	return stroke

func _process(delta: float) -> void:
	age += delta
	global_position += drift*delta
	for mat in surfaces: mat.set_shader_parameter("age",age)
	if age >= duration: queue_free()
