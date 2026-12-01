extends SceneTree

const OUT := "res://docs/3d_automation_evidence/"
const VARIANTS = preload("res://scenes/visual_tests/asset_variants.gd")
var world: Node3D
var record := false
var visual := false
var ticks := 0
var report := {}

func _initialize() -> void:
	record = "--record" in OS.get_cmdline_user_args()
	visual = record or "--visual" in OS.get_cmdline_user_args()
	create_timer(240).timeout.connect(func(): quit(1))
	check.call_deferred()

func advance(seconds: float) -> void:
	for frame in range(ceili(seconds*60)):
		if record or ticks%60 == 0: await physics_frame
		world.step(1.0/60)
		ticks += 1
		for bone in range(world.adapter.target.get_bone_count()): assert(world.adapter.target.get_bone_global_pose(bone).is_finite())

func capture(name_: String) -> void:
	if not visual: return
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OUT+name_+".png") == OK)
	if not report.has("desktop_scene_counters"): report["desktop_scene_counters"] = {}
	report.desktop_scene_counters[name_] = {"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"texture_memory_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"godot_static_allocation_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),
		"scope":"Entire captured desktop test scene; not isolated asset cost or Android performance"}

func sync_test_sockets(actor: Fighter) -> void:
	# Manual pose sampling precedes the engine's deferred attachment update.
	# Update both comparison actors' sockets from the same sampled input first.
	var rig: Skeleton3D = actor.base_character.skeleton
	for socket in rig.get_children():
		if socket is BoneAttachment3D and socket.bone_idx >= 0:
			socket.transform = rig.get_bone_global_pose(socket.bone_idx)

func check() -> void:
	var protected_saves := {}
	for service in [PlayerProgress.current(),GamePreferences.current(),GameSession.current(),OfflineRecords.current()]:
		var path: String = service.save_path
		protected_saves[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "MISSING"
	preload("res://tests/oath_test_fixture.gd").isolate("automation_guardian")
	root.get_node("CombatSound").effects_enabled = false
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1280,720); root.content_scale_size = Vector2i(1280,720)
	var fingerprint := NetworkManager.fingerprint()
	world = preload("res://scenes/visual_tests/BridgeGuardianPilot.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	var enemy: Fighter = world.enemy; var player: Fighter = world.player
	var adapter = world.adapter
	assert(adapter.target.get_bone_count() == 76)
	var hurt := enemy.hurt_volume.get_child(0).shape as CapsuleShape3D
	var shape_before := Vector2(hurt.radius,hurt.height)
	var skin_id: int = adapter.target.get_instance_id()
	report = {"engine":Engine.get_version_info().string,"rendering_method":ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"processor":OS.get_processor_name(),"gpu":RenderingServer.get_video_adapter_name(),"fixed_frame_recording":record,
		"network_rules_before":fingerprint,"variant_policy":"Low only; Medium and High resolve to same candidate; selection at scene creation, no hot mesh swap",
		"source_bones":enemy.base_character.skeleton.get_bone_count(),"target_bones":adapter.target.get_bone_count(),"android":"UNTESTED","production_promotion":false}
	enemy.start_attack("light")
	var attack_serial_before := enemy.attack_serial
	for preset in ["low","medium","high"]:
		assert(VARIANTS.resolve(preset) == VARIANTS.LOW)
		assert(GraphicsQuality.set_preset(preset) == OK)
		assert(Vector2(hurt.radius,hurt.height) == shape_before and adapter.target.get_instance_id() == skin_id)
		assert(enemy.attack_serial == attack_serial_before and enemy.attack_left > 0,"Quality change must not replace or cancel an active attack")
		world.caption.text = "Bridge Guardian / "+preset+" settings / same staged Low mesh"
		await capture("preset-"+preset)
	assert(VARIANTS.resolve("missing") == "")
	report["quality_switch_during_attack_preserves_actor"] = true
	world.reset_pair(); enemy.visual.rotation = Vector3.ZERO
	enemy.facing_lock_left = 1000
	world.caption.text = "Staged Female Warrior Low / front / existing native rig adapter"
	world.camera.position = Vector3(0,1.7,-5.7); world.camera.look_at(Vector3(0,1.2,0))
	await advance(.2); await capture("pilot-front")
	world.camera.fov = 28
	world.camera.position = Vector3(0,2.05,-1.7); world.camera.look_at(Vector3(0,2.05,0)); await capture("pilot-face-closeup")
	world.camera.position = Vector3(1.2,1.9,-2.0); world.camera.look_at(Vector3(.1,1.6,-.05)); await capture("pilot-grip-closeup")
	world.camera.position = Vector3(.6,.45,-1.8); world.camera.look_at(Vector3(0,.32,0)); await capture("pilot-boots-closeup")
	world.camera.fov = 40
	world.camera.position = Vector3(0,1.7,5.7); world.camera.look_at(Vector3(0,1.2,0)); await capture("pilot-back")
	world.camera.position = Vector3(5.7,1.7,0); world.camera.look_at(Vector3(0,1.2,0)); await capture("pilot-side")
	# Compare against the unchanged live adapter, then remove the comparison actor.
	var baseline := Fighter.new(); baseline.ai_style = "training"; world.add_child(baseline); baseline.set_physics_process(false)
	EnemyAppearance.configure(baseline,"guardian")
	baseline.opponent = player
	baseline.visual.rotation = enemy.visual.rotation
	baseline.base_character.pose_driver.active = false
	baseline.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var baseline_adapter = preload("res://scripts/boss_models/bridge_skin.gd").new()
	baseline.base_character.add_child(baseline_adapter); baseline_adapter.setup(baseline)
	var pose_samples := 0; var max_pose_delta := 0.0; var max_grip_error := 0.0
	var clips := ["idle","walk","guard_walk","block","light","heavy","thrust","sweep","deflect","hit","stagger","deathblow_victim"]
	for clip in clips:
		var length_: float = enemy.anim_player.get_animation(clip).length
		assert(baseline.anim_player.get_animation(clip).length == length_)
		for fraction in [0.0,.25,.5,.75,.99]:
			for actor in [enemy,baseline]:
				actor.anim_player.play(clip); actor.anim_player.advance(.1); actor.anim_player.seek(length_*fraction,true)
			enemy.base_character.pose_driver.reset_blend(); enemy.base_character.pose_driver.apply_pose()
			# Compare adapters under exactly the same gameplay skeleton input,
			# independent of grounding/history in two separately created actors.
			for bone in range(enemy.base_character.skeleton.get_bone_count()):
				var source: Skeleton3D = enemy.base_character.skeleton
				var target: Skeleton3D = baseline.base_character.skeleton
				target.set_bone_pose_position(bone,source.get_bone_pose_position(bone))
				target.set_bone_pose_rotation(bone,source.get_bone_pose_rotation(bone))
				target.set_bone_pose_scale(bone,source.get_bone_pose_scale(bone))
			sync_test_sockets(enemy); sync_test_sockets(baseline)
			adapter.sync_pose(); baseline_adapter.sync_pose()
			for prefix in ["HIP_","L_arm_","R_arm_","L_hand_","R_hand_","L_ankle_","R_ankle_"]:
				var a: Vector3 = enemy.visual.to_local(adapter.target.to_global(adapter.target.get_bone_global_pose(adapter.find(prefix)).origin))
				var b: Vector3 = baseline.visual.to_local(baseline_adapter.target.to_global(baseline_adapter.target.get_bone_global_pose(baseline_adapter.find(prefix)).origin))
				max_pose_delta = maxf(max_pose_delta,a.distance_to(b))
			for error in adapter.hand_errors.values(): max_grip_error = maxf(max_grip_error,float(error))
			pose_samples += 1
	# Compare actual in-engine front views without presenting optimization as a remodel.
	enemy.hide(); baseline.visual.rotation.y = 0
	world.camera.position = Vector3(0,1.7,-5.7); world.camera.look_at(Vector3(0,1.2,0))
	baseline.anim_player.play("idle"); baseline.anim_player.advance(.2)
	baseline.base_character.pose_driver.active = true
	baseline.base_character.pose_driver.reset_blend(); baseline.base_character.pose_driver.apply_pose(); baseline_adapter.sync_pose()
	world.caption.text = "Before / unchanged live Female Warrior presentation"
	await capture("baseline-front")
	baseline.queue_free(); await process_frame; enemy.show()
	report.merge({"pose_samples":pose_samples,"maximum_round_trip_joint_delta_m":max_pose_delta,"maximum_palm_proxy_error_m":max_grip_error,
		"grip_metric_note":"Proxy measurement; shoulders/fingers/cloth still need visual review. No art approval is inferred."})
	assert(max_pose_delta < .03,"Round-trip must preserve the existing adapter's joint placement")
	if "--pose-only" in OS.get_cmdline_user_args():
		var output := FileAccess.open(OUT+"blender-roundtrip-poses.json",FileAccess.WRITE)
		output.store_string(JSON.stringify(report,"\t")); output.close()
		print("PASS isolated pose comparison, max joint delta=",max_pose_delta)
		world.queue_free(); await process_frame; await process_frame; quit(); return
	world.reset_pair(); player.hide()
	world.caption.text = "Bridge Guardian Low / 30-second idle stability test"
	await advance(30)
	report["idle_simulated_seconds"] = 30
	for movement in [Vector2(0,-.5),Vector2(.5,0),Vector2(0,1),Vector2.ZERO]:
		world.caption.text = "Locomotion / walk, strafe, run and stop"
		enemy.move_axis = movement
		await advance(1.5)
	for heading in [0.0,PI*.5,PI,-PI*.5]:
		enemy.visual.rotation.y = heading; await advance(.4)
	world.reset_pair(); player.show()
	world.camera.position = Vector3(-5,3.2,-6); world.camera.look_at(Vector3(0,1.25,1))
	world.caption.text = "Guard / ten real contacting player strikes"
	enemy.begin_guard(); enemy.deflect_left = 0
	for strike in range(10):
		enemy.reaction_left = 0
		var hp := enemy.hp
		assert(enemy.receive_attack({"hp":20.0,"posture":20.0},"light",player) == "BLOCK")
		assert(enemy.hp == hp)
		await advance(.3)
	enemy.end_guard(); enemy.reaction_left = 0; enemy.begin_guard()
	assert(enemy.receive_attack({"hp":20.0,"posture":20.0},"light",player) == "DEFLECT")
	report["guard_contacts"] = 10; report["perfect_deflect"] = true
	# Every Guardian move keeps its complete existing sequence and timing authority.
	var moves := []
	for id in BossMoveCatalog.MOVES:
		var move: Dictionary = BossMoveCatalog.MOVES[id]
		if move.style != "guardian": continue
		world.reset_pair(1.5)
		enemy.hearts = 1 if int(move.phase) == 2 else 3
		enemy.ai_style = "guardian"
		enemy.move_sequence.special_ticket = enemy.ai_attack_step
		enemy.set_meta("last_successful_deflect_at",enemy.journal.elapsed)
		enemy.set_meta("last_deflected_at",enemy.journal.elapsed)
		if move.has("hp_below"): enemy.hp = enemy.max_hp*float(move.hp_below)*.9
		world.caption.text = "Original Guardian choreography / "+str(move.name)
		assert(enemy.move_sequence.begin(id),"Move must be available: "+id)
		var elapsed := 0.0
		while not enemy.move_sequence.active_id.is_empty() and elapsed < 20:
			await advance(1.0/60); elapsed += 1.0/60
		assert(enemy.move_sequence.active_id.is_empty(),"Move must finish: "+id)
		var finish := enemy.journal.events.filter(func(e): return e.action == "move_finished")
		assert(not finish.is_empty() and finish.back().data.reason == "finished",id)
		moves.append({"id":id,"simulated_seconds":elapsed,"catalog_estimate_seconds":BossMoveCatalog.duration(id)})
		await capture(id)
	report["guardian_moves"] = moves
	# Exercise the current optional spear controller on the same staged skin.
	world.reset_pair(3.1)
	enemy.ai_style = "guardian"
	enemy.weapon_controller = BossWeaponController.new(); enemy.weapon_controller.setup(enemy)
	world.caption.text = "Existing spear controller / existing hit geometry / staged skin"
	assert(enemy.weapon_controller.begin("spear_straight"))
	await advance(1.5); await capture("spear-contact")
	assert(enemy.journal.events.any(func(event): return event.action == "weapon_attack"))
	world.reset_pair()
	world.caption.text = "Thrust counter / sweep counter / posture break / final-heart transition"
	enemy.ai_style = "guardian"
	enemy.weapon_controller.select_weapon("sword")
	enemy.mikiri_left = CombatRules.MIKIRI_WINDOW
	assert(enemy.receive_attack({"hp":40.0,"posture":60.0},"thrust",player) == "MIKIRI")
	await advance(.8)
	world.reset_pair()
	assert(player.request_jump()); await advance(.15)
	enemy.start_attack("sweep")
	assert(player.try_jump_counter())
	assert(enemy.posture >= 160)
	report["thrust_and_sweep_counters"] = true
	await advance(.4)
	world.reset_pair()
	enemy.posture = enemy.max_posture; enemy.begin_stagger(); await advance(.2); await capture("posture-break")
	world.reset_pair()
	enemy.lock_for_deathblow(true); player.lock_for_deathblow(false); await advance(.9); await capture("deathblow")
	enemy.combat_locked = false; player.combat_locked = false
	enemy.hearts = 2; enemy.lose_heart()
	assert(enemy.hearts == 1 and BossMovesets.phase(enemy) == 2)
	assert(Vector2(hurt.radius,hurt.height) == shape_before and NetworkManager.fingerprint() == fingerprint)
	report["network_rules_after"] = NetworkManager.fingerprint()
	report["hurt_volume_unchanged"] = true; report["heart_phase_logic"] = "PASS"
	for path in protected_saves:
		var after := FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "MISSING"
		assert(after == protected_saves[path],"Real user save changed during isolated QA")
	report["real_user_save_files_unchanged"] = true
	report["status"] = "technical_test; needs visual owner review and named-phone evidence"
	var file := FileAccess.open(OUT+("godot-report.json" if visual else "godot-headless-report.json"),FileAccess.WRITE); file.store_string(JSON.stringify(report,"\t")); file.close()
	print("PASS isolated Guardian pilot: 76-bone Low-only fallback, ",pose_samples," pose samples; joint delta=",max_pose_delta,"; moves=",moves.size(),"; unchanged authority/hurt geometry. Android untested.")
	world.queue_free(); await process_frame; await process_frame
	quit()
