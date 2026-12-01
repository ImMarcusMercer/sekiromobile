extends SceneTree

var actors: Array[Fighter] = []
var camera: Camera3D
var caption: Label
var folder := "res://docs/player_model_update/before/"
var samples := []
var guard_review := false

func _initialize() -> void:
	if "--after" in OS.get_cmdline_user_args(): folder = "res://docs/player_model_update/after/"
	guard_review = "--guardcheck" in OS.get_cmdline_user_args()
	if guard_review: folder = "res://docs/player_guard_update/"
	build.call_deferred()

func save_frame(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+name_+".png")

func build() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("player_movement_review")
	root.get_node("CombatSound").effects_enabled = false
	DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(1280,720); root.content_scale_size = Vector2i(1280,720)
	var world := Node3D.new(); root.add_child(world)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color("202b37")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; environment.environment.ambient_light_color = Color("c4d4e5"); environment.environment.ambient_light_energy = .7; world.add_child(environment)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-40,-30,0); light.light_energy = 1.6; light.shadow_enabled = true; world.add_child(light)
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var shape := BoxShape3D.new(); shape.size = Vector3(100,1,100); var collider := CollisionShape3D.new(); collider.shape = shape; floor_.add_child(collider)
	var mesh := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = shape.size; mesh.mesh = box
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color("485365"); mat.roughness = .95; mesh.material_override = mat; floor_.add_child(mesh); world.add_child(floor_)
	camera = Camera3D.new(); camera.fov = 43; world.add_child(camera)
	var dummy := Fighter.new(); dummy.ai_style = "training"; world.add_child(dummy); dummy.position = Vector3(0,0,-30); dummy.hide(); dummy.set_physics_process(false)
	for index in range(2):
		var actor := Fighter.new(); actor.is_player = true; actor.use_profile_character = false; actor.base_character_model = "original" if index == 0 else "samurai"
		world.add_child(actor); actor.position = Vector3(-1.45 if index == 0 else 1.45,.02,0)
		actor.opponent = dummy; actor.target_locked = true
		actors.append(actor)
	var layer := CanvasLayer.new(); root.add_child(layer)
	caption = Label.new(); caption.position = Vector2(25,20); caption.add_theme_font_size_override("font_size",25); layer.add_child(caption)
	var label := Label.new(); label.position = Vector2(25,666); label.text = "Original Shinobi (left) | Samurai (right) | actual player physics, normal-speed fixed-frame review"; label.add_theme_font_size_override("font_size",19); layer.add_child(label)
	for frame in range(840):
		await physics_frame
		var move := Vector2.ZERO
		var state := "idle"
		if frame in range(60,180): move = Vector2(0,-.4); state = "walk forward"
		elif frame in range(180,300): move = Vector2(0,-1); state = "run forward"
		elif frame in range(330,450): move = Vector2(0,.5); state = "walk backward"
		elif frame in range(450,570): move = Vector2(.5,0); state = "strafe"
		elif frame in range(570,690): move = Vector2(-.4,0); state = "guard walk"
		elif frame >= 720: move = Vector2(sin((frame-720)*.04),cos((frame-720)*.04))*.6; state = "free turn"
		if guard_review:
			move = Vector2(-.35,0) if frame in range(300,420) else Vector2.ZERO
			state = "guard walk" if frame in range(300,420) else ("hold guard" if frame in range(60,420) or frame in range(540,720) else "release / idle")
		for actor in actors:
			if guard_review: actor.base_character.pose_driver.guard_side_override = 1.0 if frame < 420 else -1.0
			actor.move_axis = move
			actor.target_locked = frame < 720
			if frame in ([60,540] if guard_review else [570]): actor.begin_guard()
			if frame in ([420,720] if guard_review else [690]): actor.end_guard()
		caption.text = ("BEFORE / " if folder.contains("before") else "AFTER / ")+state
		if guard_review: caption.text = ("RIGHT guard / blade up-left / " if frame < 420 else "LEFT guard / blade up-right / ")+state
		var center: Vector3 = (actors[0].position+actors[1].position)*.5
		camera.position = center+Vector3(0,2.2,6.5 if frame < 330 else -6.5)
		if guard_review: camera.position = center+Vector3(0,2.0,6.5 if frame < 330 else -6.5)
		camera.look_at(center+Vector3.UP*1.25)
		label.text = ("Original Shinobi (left) | Samurai (right)" if frame < 330 else "Samurai (left) | Original Shinobi (right)")+" | actual player physics, fixed-frame review"
		if frame%10 == 0:
			var actor := actors[1]; var adapter = actor.base_character.get_node("SamuraiSecondBase")
			var row := {"frame":frame,"state":state,"speed":Vector2(actor.velocity.x,actor.velocity.z).length(),"bones":{}}
			for prefix in ["HIP_","L_leg_","L_knee_","L_ankle_","R_leg_","R_knee_","R_ankle_","spine_","chest_"]:
				row.bones[prefix] = actor.visual.to_local(adapter.target.to_global(adapter.target.get_bone_global_pose(adapter.find(prefix)).origin))
			samples.append(row)
		if frame in [30,95,125,195,225,275,390,500,630,775]: await save_frame("frame-%03d"%frame)
	var file := FileAccess.open(folder+"measurements.json",FileAccess.WRITE);file.store_string(JSON.stringify(samples,"\t"));file.close()
	print("CAPTURED both player movement skins: ",folder)
	quit()
