class_name ArenaSafety
extends Node3D

# Deliberate cliff falls remain possible on the bridge's two long sides.
const HEIGHT := 8.0
const THICKNESS := [.6,1.0,.6,.6,.7,.6]
const HALF_EXTENTS := [Vector2(10.9,10.9),Vector2(20.5,20.5),Vector2(12.15,12.15),Vector2(5.4,14.5),Vector2(12,12),Vector2(14.6,14.6)]
const EDGES := ["west","east","north","south"]
var style := 0
var intentional_edges:Array[String]=[]
var visuals:Node3D
var material_adapter:Node3D

func configure(index:int) -> void:
	style=clampi(index,0,5)
	name="ArenaFallProtection"
	if style==3:intentional_edges.assign(["west","east"])
	set_meta("intentional_drop_edges",intentional_edges.duplicate())
	var half:Vector2=HALF_EXTENTS[style]
	for edge in EDGES:
		if edge in intentional_edges:continue
		var across:bool=edge in ["north","south"]
		var thickness:float=THICKNESS[style]
		var body:=StaticBody3D.new();body.name="Safety_"+edge;body.set_meta("fall_protection",true)
		body.position=Vector3(0,HEIGHT*.5,half.y*(-1 if edge=="north" else 1)) if across else Vector3(half.x*(-1 if edge=="west" else 1),HEIGHT*.5,0)
		var collider:=CollisionShape3D.new();var shape:=BoxShape3D.new()
		shape.size=Vector3(half.x*2+thickness,HEIGHT,thickness) if across else Vector3(thickness,HEIGHT,half.y*2+thickness)
		collider.shape=shape;body.add_child(collider);add_child(body)
	if is_inside_tree():install_visuals()

func _ready() -> void:
	GamePreferences.current().changed.connect(install_visuals)
	install_visuals()

func install_visuals() -> void:
	if is_instance_valid(visuals):remove_child(visuals);visuals.queue_free()
	visuals=Node3D.new();visuals.name="ReadableBoundary";add_child(visuals)
	# Roof/monastery/bridge already have authored rails, end barriers or walls.
	if style not in [1,2,5]:return
	var quality:String=GamePreferences.current().data.get("graphics_preset","high")
	if quality=="custom":quality="high"
	if material_adapter==null:
		material_adapter=load("res://scripts/environments/authored_map_visual.gd").new()
	material_adapter.quality=quality;material_adapter.texture_size=512 if quality=="low" else 1024;material_adapter.material_cache.clear()
	var family:="boundary_rocks" if style==1 else "boundary_wall"
	var kit:PackedScene=load("res://assets/environments/map_kit/"+family+"_"+quality+".glb")
	var half:Vector2=HALF_EXTENTS[style]
	var batches:={}
	for edge in EDGES:
		if edge in intentional_edges:continue
		var across:bool=edge in ["north","south"]
		var span:float=(half.x if across else half.y)*2
		var count:=ceili(span/3.0)
		for index in range(count):
			var segment:Node3D=kit.instantiate();visuals.add_child(segment)
			var along:float=-span*.5+(index+.5)*span/count
			segment.position=Vector3(along,-.02,half.y*(-1 if edge=="north" else 1)) if across else Vector3(half.x*(-1 if edge=="west" else 1),-.02,along)
			segment.rotation.y=0 if across else PI*.5
			segment.scale.x=span/count/3.0
			material_adapter.bind_materials(segment)
			for mesh in segment.find_children("*","MeshInstance3D",true,false):
				var material:Material=mesh.get_active_material(0)
				var key:=str(mesh.mesh.get_instance_id())+":"+str(material.get_instance_id())
				if not batches.has(key):batches[key]={"mesh":mesh.mesh,"material":material,"shadow":mesh.cast_shadow,"transforms":[]}
				batches[key].transforms.append(global_transform.affine_inverse()*mesh.global_transform)
			visuals.remove_child(segment);segment.free()
	for data in batches.values():
		var batch:=MultiMeshInstance3D.new();batch.name="BoundaryBatch"
		var instances:=MultiMesh.new();instances.transform_format=MultiMesh.TRANSFORM_3D;instances.mesh=data.mesh;instances.instance_count=data.transforms.size()
		for index in range(instances.instance_count):instances.set_instance_transform(index,data.transforms[index])
		batch.multimesh=instances;batch.material_override=data.material;batch.cast_shadow=data.shadow;visuals.add_child(batch)

func _exit_tree() -> void:
	if is_instance_valid(material_adapter):material_adapter.free()
