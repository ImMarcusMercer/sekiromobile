extends SceneTree

const OUT := "res://docs/shoulder_roll_evidence/"
var before := false

func _initialize() -> void:
	before="--before" in OS.get_cmdline_user_args()
	create_timer(120).timeout.connect(func():quit(1))
	run.call_deferred()

func shot(path_:String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+path_+".png")

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("player_safety_review")
	root.get_node("CombatSound").effects_enabled=false
	root.size=Vector2i(1280,720);root.content_scale_size=root.size
	DirAccess.make_dir_recursive_absolute(OUT)
	var world:=Node3D.new();root.add_child(world)
	var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#26323a");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#b1c4d2");env.environment.ambient_light_energy=.65;world.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-30,0);sun.light_energy=1.2;world.add_child(sun)
	var camera:=Camera3D.new();camera.current=true;camera.fov=43;world.add_child(camera)
	for model in ["samurai"]:
		var actor:=Fighter.new();actor.is_player=true;actor.use_profile_character=false;actor.base_character_model=model
		world.add_child(actor);actor.set_physics_process(false)
		for pose in ["idle","guard_right","guard_left","charge","thrust"]:
			actor.clear_actions();actor.base_character.pose_driver.reset_blend()
			actor.base_character.pose_driver.guard_side_override=-1 if pose=="guard_left" else 1
			if pose.begins_with("guard"):actor.begin_guard()
			elif pose=="charge":
				actor.light_pending=true;actor.light_held=true;actor.anim_player.play("charge")
			elif pose=="thrust":actor.start_attack("thrust")
			else:actor.anim_player.play("idle")
			actor.anim_player.seek(.12 if pose=="thrust" else .2,true)
			actor.anim_player.pause()
			for tick in range(18):
				actor.base_character.pose_driver.apply_pose()
				await process_frame
			var prefix:String=model+("-before-" if before else "-after-")+pose
			camera.position=Vector3(2.8,2.5,4.5);camera.look_at(Vector3(0,1.35,0))
			await shot(prefix+"-body")
			camera.position=Vector3(-2.8,2.5,-4.5);camera.look_at(Vector3(0,1.35,0))
			await shot(prefix+"-front")
			camera.position=Vector3(-1.6,2.45,-2.4);camera.look_at(Vector3(0,1.90,0))
			await shot(prefix+"-shoulder")
			var rig:=actor.base_character.skeleton
			var left:int=rig.find_bone("hand_l")
			var adapter=actor.base_character.get_node_or_null("SamuraiSecondBase")
			if adapter!=null:
				adapter.sync_pose();rig=adapter.target;left=adapter.find("L_hand_")
				if pose=="idle":
					for tag in ["chest_","L_shoulder_","L_arm_","L_armojian_","L_forarm_","R_shoulder_","R_arm_","R_armojian_"]:
						var b:int=adapter.find(tag)
						print(tag," rest ",rig.to_global(rig.get_bone_global_rest(b).origin)," posed ",rig.to_global(rig.get_bone_global_pose(b).origin)," local ",rig.get_bone_pose_position(b))
			var hand:Vector3=rig.to_global(rig.get_bone_global_pose(left).origin)
			camera.position=hand+Vector3(-.65,.22,.55);camera.look_at(hand)
			await shot(prefix+"-left-hand")
			camera.position=hand+Vector3(-.65,.22,-.55);camera.look_at(hand)
			await shot(prefix+"-left-hand-front")
		actor.queue_free();await process_frame;await process_frame
	print("PASS player pose review before=",before)
	quit()

