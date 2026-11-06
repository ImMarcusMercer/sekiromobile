extends SceneTree

func _initialize() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	call_deferred("check")

func capture(label_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-motion-" + label_ + ".png")

func check() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
	var arena = load("res://scenes/Main.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.encounter_mechanics.set_process(false)
	var actor: Fighter = arena.player
	var enemy: Fighter = arena.enemy
	enemy.set_physics_process(false)
	enemy.position = Vector3(0,0.1,-3)
	actor.position = Vector3(0,0.1,2)
	var pose := actor.base_character.pose_driver
	var trail := actor.get_node("WhiteWeaponTrail") as WeaponTrail
	await create_timer(0.1).timeout
	var planted_frames := 0
	var largest_step := 0.0
	var previous := {}
	for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP,Vector2(1,1).normalized(),Vector2(-1,-1).normalized()]:
		actor.position = Vector3(0,0.1,2)
		actor.move_axis = direction
		previous.clear()
		for frame in range(24):
			await physics_frame
			await process_frame
			for side in ["l","r"]:
				var foot: Transform3D = pose.last_pose["foot_"+side]
				assert(foot.origin.is_finite() and foot.basis.is_finite())
				if pose.contact_points.has(side):
					var contact: Vector3 = pose.contact_points[side]
					if previous.has(side) and contact.is_equal_approx(previous[side]): planted_frames += 1
					previous[side] = contact
			largest_step = maxf(largest_step,pose.motion_blend)
		await capture("gait-"+str(direction))
	assert(planted_frames > 20,"Locomotion must retain world-space contacts across frames")
	assert(largest_step > 0.7)
	actor.move_axis = Vector2.ZERO
	await create_timer(0.2).timeout
	assert(Vector2(actor.velocity.x,actor.velocity.z).length()<0.02,"Stopping must settle without sliding")
	actor.set_physics_process(false)
	actor.position = Vector3(0,0.1,1)
	var count := 0
	for kind in ["heavy","thrust","spin","sweep","grab","art_whirlwind","art_gale","art_descent","art_flow"]:
		actor.reset_for_practice()
		actor.position = Vector3(0,0.1,1)
		actor.start_attack(kind)
		var peak := 0
		var time := 0.0
		while actor.attack_left > 0:
			actor._physics_process(1.0/60)
			time += 1.0/60
			await create_timer(1.0/60).timeout
			peak = maxi(peak,trail.samples.size())
			for bone in pose.last_pose.values(): assert(bone.origin.is_finite() and bone.basis.is_finite())
			if actor.attack_impact_left < 0.02 and actor.attack_impact_left > -0.02:
				await capture(kind+"-strike")
		assert(peak>=3,"Special must produce continuous blade samples: "+kind)
		count += 1
		actor.clear_actions()
		await create_timer(0.28).timeout
		assert(trail.samples.is_empty() and trail.ribbon.get_surface_count()==0,"Interrupted/finished trails must expire")
	actor.reset_for_practice()
	actor.focus = 100
	GameSession.current().art_slots = ["ash_reversal", "", ""]
	assert(actor.activate_art("ash_reversal"))
	var defensive_peak := 0
	for frame in range(24):
		actor._physics_process(1.0/60)
		await create_timer(1.0/60).timeout
		defensive_peak = maxi(defensive_peak,trail.samples.size())
	assert(defensive_peak >= 3,"Defensive art must have a white blade trail too")
	actor.clear_actions()
	await create_timer(0.3).timeout
	# All five arts include a genuine supporting step, distinct from static idle.
	for clip_name in ["art_whirlwind","art_gale","art_descent","art_flow","art_reversal"]:
		var clip := actor.anim_player.get_animation(clip_name)
		var index := clip.find_track(NodePath("EditableLowPolyVisual/LeftBoot:position"),Animation.TYPE_VALUE)
		assert(index>=0 and clip.track_get_key_count(index)>=4)
	var sheath := actor.base_character.skeleton.get_node("ScabbardBack/BackScabbard") as MeshInstance3D
	assert(sheath.mesh is ArrayMesh and sheath.get_child_count()>=6)
	assert(actor.base_character.skeleton.find_children("Outfit*","BoneAttachment3D",true,false).size()>20)
	CombatEffects.burst(arena,actor.position+Vector3(0.9,2.0,-0.2),"DEFLECT")
	await create_timer(0.07).timeout
	await capture("clash")
	await create_timer(0.9).timeout
	CombatEffects.lightning_strike(arena,actor.position+Vector3(-1.0,0,0))
	await create_timer(0.04).timeout
	await capture("lightning")
	assert(arena.find_children("WhiteLightningTrail*","MeshInstance3D",true,false).size()==1)
	await create_timer(0.3).timeout
	assert(arena.find_children("WhiteLightningTrail*","MeshInstance3D",true,false).is_empty())
	assert(arena.find_children("ClashEmbers*","CPUParticles3D",true,false).is_empty())
	print("PASS: directional planted gait, smooth stops, finite articulated poses, ",count," continuous special trails with cleanup, five arts' supporting steps, layered clothes, detailed sheath and bright clash cleanup")
	quit()
