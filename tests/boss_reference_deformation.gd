extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("boss_reference_deformation")
	GamePreferences.current().data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = false
	var reports := []
	for style in ["father","oath"]:
		var actor := Fighter.new(); actor.ai_style = style
		actor.set_meta("boss_model_role","dusk_father" if style=="father" else "last_oath")
		root.add_child(actor); actor.set_physics_process(false)
		EnemyAppearance.configure(actor,style)
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var names: Array = ["light","light_reverse","cross_cut","double_cut","rising_cut","overhead_cut","heavy","advancing","retreat","thrust","sweep"]
		if style=="oath":
			names.clear()
			for clip: String in actor.anim_player.get_animation_list():
				if clip.begins_with("oath/") and clip not in ["oath/equip","oath/storm_awaken"]: names.append(clip)
		var maximum := 0.0; var samples := 0; var finite := true
		var adapter = actor.base_character.get_node_or_null("ImportedBossSkin")
		for clip: String in names:
			actor.clear_actions(); actor.reaction_left = 0
			if style=="father": actor.start_attack(clip)
			else:
				var animation := actor.anim_player.get_animation(clip)
				actor.attack_left = animation.length; actor.attack_kind = str(animation.get_meta("attack","light"))
				actor.get_node("OathEquipment").select_weapon(str(animation.get_meta("weapon","sword")))
				actor.anim_player.play(clip)
			var animation := actor.anim_player.get_animation(actor.anim_player.assigned_animation)
			for frame in range(21):
				actor.attack_left = maxf(.001,animation.length)
				actor.anim_player.seek(animation.length*frame/20.0,true)
				actor.base_character.pose_driver.apply_pose()
				if adapter!=null:
					adapter.sync_pose()
					for error in adapter.hand_errors.values(): maximum = maxf(maximum,float(error))
				for bone in range(actor.base_character.skeleton.get_bone_count()):
					var pose := actor.base_character.skeleton.get_bone_global_pose(bone)
					finite = finite and pose.is_finite()
				samples += 1
		assert(finite,"Non-finite skeletal transform")
		if adapter!=null: assert(maximum<.04,"Native retargeted palm drift exceeded 4cm")
		reports.append({"style":style,"clips":names.size(),"samples":samples,"native_hand_error_max_m":maximum if adapter!=null else null,"finite_transforms":finite,"native_adapter":adapter!=null})
		print("DEFORMATION ",reports.back())
		if style=="father":
			var floor_ := StaticBody3D.new(); var col := CollisionShape3D.new(); var box := BoxShape3D.new()
			box.size = Vector3(30,1,30); col.shape = box; floor_.add_child(col); floor_.position.y = -.5; root.add_child(floor_)
			var target := Fighter.new(); target.is_player = true; root.add_child(target); target.set_physics_process(false)
			target.position = Vector3(0,.01,-5); actor.opponent = target; target.opponent = actor
			actor.reset_for_practice(); actor.position = Vector3(0,.01,0); actor.visual.rotation = Vector3.ZERO
			GamePreferences.current().data.advanced_enemy_ai = true
			await physics_frame
			actor.start_attack("overhead_cut"); var start := actor.position
			var anchor := Vector3.ZERO; var found := false; var drift := 0.0
			for frame in range(25):
				await physics_frame
				actor.simulate_step(1.0/60); actor.anim_player.advance(1.0/60)
				actor.base_character.pose_driver.apply_pose()
				if actor.base_character.pose_driver.boss_foot_contacts.has("l"):
					var rig := actor.base_character.skeleton
					var foot := rig.to_global(rig.get_bone_global_pose(rig.find_bone("foot_l")).origin)
					if not found: anchor = foot; found = true
					drift = maxf(drift,Vector2(foot.x-anchor.x,foot.z-anchor.z).length())
			assert(found and actor.position.distance_to(start)>.1)
			assert(drift<.04,"Support-foot drift exceeded 4cm during committed advance: "+str([drift,actor.position,start,anchor,actor.base_character.pose_driver.boss_foot_contacts]))
			reports.back()["support_foot_drift_m"] = drift
			print("PASS actual moving-root support-foot drift ",drift,"m")
			actor.opponent = null; target.opponent = null; target.queue_free(); floor_.queue_free()
		actor.queue_free(); await process_frame
	var output := FileAccess.open("res://docs/boss_pressure_evidence/deformation.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(reports,"\t")); output.close()
	print("PASS finite deformation samples; native grip errors reported separately, visual collision review remains necessary")
	quit()
