extends SceneTree

var player: Fighter
var father: Fighter
func _initialize() -> void:
	create_timer(90).timeout.connect(func():quit(1))
	run.call_deferred()

func reset_pair(distance: float) -> void:
	for actor in [player,father]: actor.reset_for_practice(); actor.move_axis = Vector2.ZERO
	player.position = Vector3(0,.02,0); father.position = Vector3(0,.02,-distance)
	player.visual.rotation = Vector3.ZERO; father.visual.rotation = Vector3(0,PI,0)
	father.ai_style = "training"; father.enemy_ai = null
	player.rng.seed = 2345; father.rng.seed = 5432
	player.focus = 100; player.target_locked = false

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("combat_punishment_review")
	GameSession.current().mode = "test"
	GamePreferences.current().data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = true
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	var world := Node3D.new(); root.add_child(world)
	var arena := ArenaBuilder.new(); world.add_child(arena); arena.build(0)
	player = Fighter.new(); player.is_player = true; player.use_profile_character = false; player.base_character_model = "samurai"
	father = Fighter.new(); father.set_meta("boss_model_role","dusk_father")
	world.add_child(player); world.add_child(father); player.opponent = father; father.opponent = player
	EnemyAppearance.configure(father,"father"); reset_pair(2.1)
	var out := "res://docs/combat_punishment_evidence/"; DirAccess.make_dir_recursive_absolute(out)
	# Editable control resource; no damage callbacks or mismatched native tracks.
	var library := AnimationLibrary.new()
	for name_ in father.anim_player.get_animation_library("arsenal").get_animation_list():
		if name_.begins_with("boss_posture_") or name_.begins_with("peril_"): library.add_animation(name_,father.anim_player.get_animation("arsenal/"+name_).duplicate(true))
	ResourceSaver.save(library,"res://asset_staging/combat_punishment/recovery_controls.tres")
	var camera := Camera3D.new(); camera.fov = 47; world.add_child(camera)
	var layer := CanvasLayer.new(); root.add_child(layer)
	var caption := Label.new(); caption.position = Vector2(20,18); caption.add_theme_font_size_override("font_size",24); caption.add_theme_color_override("font_outline_color",Color.BLACK); caption.add_theme_constant_override("outline_size",5); layer.add_child(caption)
	var title := "Dusk Father / two-hand posture recovery / damage does not interrupt"
	for frame in range(840):
		await physics_frame
		if frame == 40:
			father.posture = 650; father.ai_style = "father"; assert(father.try_boss_posture_recovery()); father.ai_style = "training"
		if frame in [70,105]: player.command("light_down")
		if frame in [74,109]: player.command("light_up")
		if frame == 200:
			reset_pair(6.0); GameSession.current().art_slots = ["spear_pierce","",""]; title = "Spear Pierce / 75% katana-thrust dash / wall and target collision retained"
		if frame == 230: assert(player.use_art(0))
		if frame == 320: reset_pair(1.6); title = "Perilous sweep / 300-400 damage / backward fall and directional roll"
		if frame == 340: father.start_attack("sweep")
		if frame == 480: assert(player.start_dash(Vector2.RIGHT))
		if frame == 565:
			reset_pair(2.0); father.position = Vector3(2,.02,0); title = "Side impact / left fall / directional recovery"
		if frame == 600: father.start_attack("sweep")
		if frame == 730: assert(player.start_dash(Vector2.DOWN))
		caption.text = title+"\nPlayer HP %.0f    Boss posture %.0f    %.2fs"%[player.hp,father.posture,frame/60.0]
		var center := (player.position+father.position)*.5
		# Frame the full standing-to-floor silhouette and the sideways push.
		camera.position = center+Vector3(-7.0,4.4,6.0); camera.look_at(center+Vector3.UP*.85)
		if frame in [110,150,254,420,460,510,685,720,760]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out+"frame-%04d.png"%frame)
	print("PASS actual GL review: channel, spear dash, backward/side knockdown and directional recoveries")
	quit()
