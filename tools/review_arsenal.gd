extends SceneTree

var camera: Camera3D
var actor: Fighter
var caption: Label
const OUT := "res://docs/arsenal_evidence/"

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	build.call_deferred()

func capture(id: String, text: String) -> void:
	caption.text = text
	for frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OUT+id+".png") == OK)

func build() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("arsenal_review")
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	var world := Node3D.new(); root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("17212b")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("c8d5e5")
	environment.environment.ambient_light_energy = .65
	world.add_child(environment)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-35,-30,0); light.light_energy = 1.8; world.add_child(light)
	var fill := OmniLight3D.new(); fill.position = Vector3(-3,3,1); fill.light_energy = 2; fill.omni_range = 10; world.add_child(fill)
	camera = Camera3D.new(); camera.fov = 42; world.add_child(camera)
	var floor_ := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(30,30); floor_.mesh = plane
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color("283340"); mat.roughness = .9; floor_.material_override = mat; world.add_child(floor_)
	var layer := CanvasLayer.new(); root.add_child(layer)
	caption = Label.new(); caption.position = Vector2(30,24); caption.add_theme_font_size_override("font_size",25); layer.add_child(caption)
	for choice in ["original","samurai"]:
		GameSession.current().base_character_choice = choice
		actor = Fighter.new(); actor.is_player = true; world.add_child(actor); actor.set_physics_process(false)
		actor.anim_player.play("idle"); actor.anim_player.advance(.1)
		camera.position = Vector3(-3.8,2.1,-4.4); camera.look_at(Vector3(0,1.25,0))
		await capture(choice+"-front","Mortal Blade / "+choice+" / empty left hip saya")
		camera.position = Vector3(-3.2,2.3,4.4); camera.look_at(Vector3(0,1.35,0))
		await capture(choice+"-back","Mortal Blade / "+choice+" / original stowed red blade")
		if choice == "original":
			camera.position = Vector3(-4.3,2.7,-4.8); camera.look_at(Vector3(0,1.1,-.5))
			for id in ["spear_pierce","spear_reaping","spear_drive","hammer_crash","hammer_wheel","hammer_quake","one_mind"]:
				actor.clear_actions(); actor.focus = 100; actor.art_cooldowns.clear()
				GameSession.current().art_slots = [id,"",""]
				assert(actor.use_art(0))
				actor.anim_player.advance(.1)
				if id == "one_mind":
					actor.arsenal.sync_visuals()
					await capture("one-mind-hold","One Mind / held stance / no damage before release")
					actor.arsenal.release(0)
					actor.anim_player.advance(.1)
				actor.anim_player.seek(float(CombatRules.attack_profile(SkillCatalog.ARTS[id].attack).startup),true)
				await capture(id,"Mortal Blade / "+SkillCatalog.ARTS[id].name+" / contact pose")
			actor.clear_actions(); actor.anim_player.play("arsenal/prone"); actor.anim_player.advance(.1); actor.anim_player.seek(.9,true)
			await capture("prone","Backstab reaction / face-first prone pose")
		actor.queue_free(); await process_frame
	var panel := ColorRect.new(); panel.color = Color("111923"); panel.size = Vector2(1280,720); layer.add_child(panel)
	var index := 0
	for id in ["spear_pierce","spear_reaping","spear_drive","hammer_crash","hammer_wheel","hammer_quake","one_mind"]:
		var tile := TextureRect.new(); tile.texture = UIIcons.get_icon(id); tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tile.size = Vector2(192,192); tile.position = Vector2(40+(index%4)*305,70+(index/4)*310); panel.add_child(tile)
		var label := Label.new(); label.text = SkillCatalog.ARTS[id].name; label.position = tile.position+Vector2(0,204); label.add_theme_font_size_override("font_size",19); panel.add_child(label)
		index += 1
	await capture("icons","Seven generated runtime Art icons")
	print("PASS rendered arsenal evidence: original/Samurai front/back, seven contacts, held draw stance, prone and icons")
	quit()
