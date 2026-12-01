extends SceneTree

const OUT := "res://docs/shoulder_roll_evidence/"

func _initialize() -> void:
	create_timer(180).timeout.connect(func():quit(1))
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("directional_roll_movie")
	root.get_node("CombatSound").effects_enabled=false
	root.size=Vector2i(1280,720);root.content_scale_size=root.size
	var world:=Node3D.new();root.add_child(world)
	var arena:=ArenaBuilder.new();world.add_child(arena);arena.build(0)
	var camera:=Camera3D.new();world.add_child(camera);camera.current=true
	camera.position=Vector3(-5,4.5,7);camera.look_at(Vector3(0,1,0));camera.fov=49
	var actors:Array[Fighter]=[]
	for model in ["original","samurai"]:
		var actor:=Fighter.new();actor.is_player=true;actor.use_profile_character=false;actor.base_character_model=model
		world.add_child(actor);actor.set_physics_process(false);actors.append(actor)
	var layer:=CanvasLayer.new();root.add_child(layer)
	var label:=Label.new();layer.add_child(label);label.position=Vector2(24,24)
	label.add_theme_font_size_override("font_size",25)
	label.add_theme_color_override("font_outline_color",Color.BLACK);label.add_theme_constant_override("outline_size",6)
	var names:=["FORWARD","FORWARD RIGHT","RIGHT","BACK RIGHT","BACKWARD","BACK LEFT","LEFT","FORWARD LEFT"]
	for frame in range(800):
		await physics_frame
		var index:=frame/100
		var phase:=frame%100
		var direction:=Vector2(sin(index*PI/4),-cos(index*PI/4))
		for i in range(actors.size()):
			var actor:=actors[i]
			if phase==0:
				actor.reset_for_practice();actor.position=Vector3(-1.7 if i==0 else 1.7,.03,0)
				actor.visual.rotation=Vector3(-PI*.49,0,0);actor.visual.position.y=.23
				actor.prone_waiting=true;actor.anim_player.play("arsenal/prone_hold",0)
			if phase==15:assert(actor.start_dash(direction))
			actor.anim_player.advance(1.0/60)
			actor.simulate_step(1.0/60)
		label.text="Original (left) / Samurai (right)\n"+names[index]+" / hold movement + ROLL / same 0.95 s recovery"
		if phase in [8,32,61,87]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT+"roll-"+str(index)+"-"+str(phase)+".png")
	print("PASS actual Godot eight-direction recovery recording, both player models")
	quit()
