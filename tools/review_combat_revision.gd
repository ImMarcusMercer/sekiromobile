extends SceneTree

const OUT := "res://docs/combat_revision_evidence/"
var model := "samurai"
var captured := {}
var pending_captures: Array[String] = []

func _initialize() -> void:
	if "--original" in OS.get_cmdline_user_args(): model = "original"
	create_timer(180).timeout.connect(func(): quit(1))
	run.call_deferred()

func capture(name_: String) -> void:
	if captured.has(name_): return
	captured[name_] = true
	pending_captures.append(name_)

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("combat_revision_review_"+model)
	root.get_node("CombatSound").effects_enabled = false
	GamePreferences.current().data.advanced_enemy_ai = true
	root.size = Vector2i(1280,720); root.content_scale_size = root.size
	DirAccess.make_dir_recursive_absolute(OUT)
	var session := GameSession.current(); session.mode = "sandbox"
	session.sandbox_config.player = model; session.sandbox_config.opponent = "dusk_father"
	session.sandbox_config.arts = ["one_mind","spear_pierce","hammer_crash"]
	session.sandbox_config.arena = 2; session.sandbox_config.behavior = "idle"
	var scene = load("res://scenes/FreeTraining.tscn").instantiate(); root.add_child(scene)
	scene.set_sandbox_open(false); scene.set_process(false)
	for child in scene.get_children():
		if child is CanvasLayer: child.hide()
	var layer := CanvasLayer.new(); root.add_child(layer)
	var caption := Label.new(); caption.position = Vector2(24,20); caption.add_theme_font_size_override("font_size",25); layer.add_child(caption)
	var clock := Label.new(); clock.position = Vector2(24,60); clock.add_theme_font_size_override("font_size",18); layer.add_child(clock)
	for label in [caption,clock]:
		label.add_theme_color_override("font_outline_color",Color.BLACK); label.add_theme_constant_override("outline_size",5)
	var player: Fighter = scene.player; var father: Fighter = scene.enemy
	father.ai_style = "training"; player.focus = 100
	player.position = Vector3(0,.2,1); father.position = Vector3(0,.2,-1.4)
	player.visual.rotation.y = 0; father.visual.rotation.y = PI
	scene.camera.fov = 51
	for tick in range(30): await physics_frame
	assert(player.use_art(0))
	var committed := false; var hit := false; var rolled := false
	for frame in range(1020):
		await physics_frame
		var state := "PREPARE / WALK AT 30% SPEED"
		player.move_axis = Vector2(.35,0) if frame<100 else Vector2.ZERO
		if frame==120: player.command("art_release",{"slot":0})
		if frame==230: player.command("light_down")
		if frame==232: player.command("light_up")
		if frame in range(120,420):
			state = "ONE MIND / "+("UPWARD DRAW" if player.arsenal.elapsed<.4 else "1.3 SECOND PAUSE")
			if player.arsenal.active_art=="one_mind" and player.arsenal.elapsed>=1.65: state = "ONE MIND / SIX RAPID CUTS"
			if player.arsenal.active_art=="one_mind_finish": state = "BUFFERED FINISHER / SIDEWAYS CUT + SHORT DASH"
			if player.attack_left<=0: state = "ONE MIND / RECOVERY"
		if frame==420:
			player.reset_for_practice(); father.reset_for_practice()
			player.position = Vector3(0,.2,1); father.position = Vector3(0,.2,-1.5)
			player.visual.rotation = Vector3.ZERO; father.visual.rotation = Vector3(0,PI,0)
			father.ai_style = "training"; father.enemy_ai = null
		if frame==450:
			father.ai_style = "father"; father.enemy_ai = EnemyAIController.new(); father.enemy_ai.setup(father); father.enemy_ai.next_pressure=100
			father.enemy_ai.sampled_phase = BossMovesets.phase(father)
			father.enemy_ai.profile.aggression = 0; father.enemy_ai.profile.recognition = 0
			player.command("light_down")
			print("REVIEW CHARGE ",player.light_pending," ready=",player.journal.can_act(player)," ai=",father.ai_style," advanced=",GamePreferences.current().data.advanced_enemy_ai)
		if frame==620:
			print("REVIEW COUNTER ",father.journal.events.filter(func(e): return e.action.begins_with("father_"))," states ",player.position," / ",father.position," hp=",player.hp)
		if frame>=420:
			state = "DUSK FATHER / MIKIRI READ"
			if father.enemy_ai != null and father.enemy_ai.read_counter != null and father.enemy_ai.read_counter.state=="vault":
				state = "DUSK FATHER / TUCKED VAULT + TURN"
				if father.enemy_ai.read_counter.vault_time>.43: capture("vault-apex")
			if father.attack_kind=="father_backstab" and father.attack_left>0:
				state = "DUSK FATHER / RAISED-SWORD WIND-UP" if father.attack_impact_left>0 else "DUSK FATHER / STAB, HOLD, WITHDRAW"
				committed = true
				if father.attack_impact_left<.32 and father.attack_impact_left>.15: capture("windup")
				elif father.attack_impact_left<-.12: capture("backstab")
			if player.prone_waiting:
				hit = true
				father.ai_style = "training"; father.enemy_ai = null
				state = "PLAYER / FACE-FIRST COLLAPSE" if player.prone_left>0 else "PLAYER / STAYS DOWN UNTIL MOVE + DASH"
				if player.prone_left<.5 and player.prone_left>.1: capture("collapse")
				if player.prone_left<=0: capture("down")
			if frame==870:
				assert(player.start_dash(Vector2(-1,0))); rolled = true
			if player.roll_recovery_left>0:
				state = "PLAYER / ROLL OVER THEN STAND"
				if player.roll_elapsed>.18: capture("roll")
			if frame>940: state = "PLAYER / CONTROL RESTORED"; capture("standing")
		var center: Vector3 = (player.position+father.position)*.5; center.y=0
		scene.camera.position = center+Vector3(6,4.2,8)
		scene.camera.look_at(center+Vector3.UP*2.1)
		caption.text = model.to_upper()+" / "+state
		clock.text = "Actual Godot rigs and combat / %.2fs / fixed-frame review, normal playback speed"%(frame/60.0)
		if frame==48: capture("hold-walk")
		if frame==142: capture("upward-slash")
		if frame==193: capture("pause")
		if frame==237: capture("rapid-cuts")
		if frame==273: capture("finisher")
		if not pending_captures.is_empty():
			await RenderingServer.frame_post_draw
			for shot in pending_captures:
				root.get_texture().get_image().save_png(OUT+model+"-"+shot+".png")
			pending_captures.clear()
	if not (committed and hit and rolled and not player.prone_waiting and player.roll_recovery_left==0):
		print("REVIEW FAILED committed=",committed," hit=",hit," rolled=",rolled," events=",father.journal.events.filter(func(e): return e.action.begins_with("father_")))
		quit(1); return
	var file := FileAccess.open(OUT+model+"-review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"model":model,"father_native_role":father.get_meta("imported_model_role",""),"counter_backstab_connected":hit,"manual_roll_completed":rolled,"captures":captured.keys(),"fingerprint":NetworkManager.fingerprint(),"capture":"Fixed 60 Hz Godot MovieWriter; not a device benchmark"},"\t"));file.close()
	print("PASS normal-speed revised combat review: ",model," native Father counter, floor hold and manual roll")
	scene.queue_free(); layer.queue_free(); await process_frame; await process_frame
	quit()
