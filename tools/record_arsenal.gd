extends SceneTree

var player: Fighter
var enemy: Fighter
var label: Label
const IDS := ["spear_pierce","spear_reaping","spear_drive","hammer_crash","hammer_wheel","hammer_quake","one_mind"]

func _initialize() -> void:
	build.call_deferred()

func reset_pair(distance: float) -> void:
	player.reset_for_practice(); enemy.reset_for_practice()
	player.position = Vector3.ZERO; enemy.position = Vector3(0,0,-distance)
	player.velocity = Vector3.ZERO; enemy.velocity = Vector3.ZERO
	player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
	player.move_axis = Vector2.ZERO; enemy.move_axis = Vector2.ZERO
	player.focus = 100; enemy.ai_style = "training"

func build() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("arsenal_recording")
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(1280,720); root.content_scale_size = Vector2i(1280,720)
	var world := Node3D.new(); root.add_child(world)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("17212b")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_energy = .65
	world.add_child(environment)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-35,-30,0); light.light_energy = 1.8; world.add_child(light)
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(30,1,30); collision.shape = box; floor_.add_child(collision)
	var floor_mesh := MeshInstance3D.new(); var shape := BoxMesh.new(); shape.size = box.size; floor_mesh.mesh = shape
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color("283340"); mat.roughness = .9; floor_mesh.material_override = mat
	floor_.add_child(floor_mesh); world.add_child(floor_)
	var camera := Camera3D.new(); camera.position = Vector3(-6,3.5,5); world.add_child(camera); camera.look_at(Vector3(0,1,-1))
	player = Fighter.new(); player.is_player = true; world.add_child(player)
	enemy = Fighter.new(); enemy.ai_style = "training"; world.add_child(enemy)
	player.opponent = enemy; enemy.opponent = player
	var layer := CanvasLayer.new(); root.add_child(layer)
	label = Label.new(); label.position = Vector2(25,20); label.add_theme_font_size_override("font_size",24); layer.add_child(label)
	var status := Label.new(); status.position = Vector2(25,660); status.add_theme_font_size_override("font_size",21); layer.add_child(status)
	for frame in range(1800):
		await physics_frame
		var section := frame/180
		var local := frame%180
		if frame < 1260:
			var id: String = IDS[section]
			if local == 0:
				reset_pair(3.1 if id.begins_with("spear") else 2.2)
				GameSession.current().art_slots = [id,"",""]
				label.text = "Mortal Blade / "+SkillCatalog.ARTS[id].name
			if local == 25: assert(player.use_art(0))
			if id == "one_mind" and local == 80: player.command("art_release",{"slot":0})
		elif frame == 1260:
			reset_pair(2.5); enemy.ai_style = "father"
			enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy)
			enemy.enemy_ai.next_pressure = 100
			enemy.enemy_ai.sampled_phase = BossMovesets.phase(enemy)
			enemy.enemy_ai.profile.aggression = 0; enemy.enemy_ai.profile.recognition = 0
			GamePreferences.current().data.advanced_enemy_ai = true
			label.text = "Dusk Father / thrust read > Mikiri > vault > backstab > prone"
		elif frame == 1285: player.command("light_down")
		elif frame == 1580:
			reset_pair(2.2); enemy.ai_style = "oath"
			enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy)
			enemy.enemy_ai.next_pressure = 100
			enemy.enemy_ai.sampled_phase = BossMovesets.phase(enemy)
			enemy.enemy_ai.profile.aggression = 0; enemy.enemy_ai.profile.recognition = 0
			GameSession.current().art_slots = ["one_mind","",""]
			label.text = "The Last Oath / One Mind sidestep and guard response"
		elif frame == 1600: assert(player.use_art(0))
		elif frame == 1635: player.command("art_release",{"slot":0})
		status.text = "Player HP %d / posture %d     Opponent HP %d / posture %d    |    60 Hz fixed-frame engine capture" % [player.hp,player.posture,enemy.hp,enemy.posture]
		if frame in [1330,1355,1390,1660]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/arsenal_evidence/combat-%d.png"%frame)
	print("PASS captured 30 seconds at normal simulation speed; fixed-frame rendering is not a performance benchmark")
	quit()
