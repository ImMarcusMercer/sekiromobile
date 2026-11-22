extends SceneTree

# Live Stage 54 simulation with normal Fighter damage routing. Captures are
# evidence of the actual implementation, not reference art or mock scenes.
var output := "res://docs/isshin/evidence/"

func _initialize() -> void:
	create_timer(120).timeout.connect(func():quit(1))
	call_deferred("review")

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(output+label+".png")
	assert(error==OK)

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("rendered_stage")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.size = Vector2i(1280,720)
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	root.get_node("CombatSound").effects_enabled = false
	var scene = load("res://scenes/bosses/last_oath.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	var boss: Fighter = scene.enemy
	var player: Fighter = scene.player
	assert(boss.ai_style=="oath")
	boss.set_physics_process(false)
	player.set_physics_process(false)
	boss.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	scene.camera.position = Vector3(5.5,3.0,-7)
	scene.camera.look_at(Vector3(0,1.4,0))
	var evidence := []
	for fps in [30,60]:
		Engine.max_fps = fps
		var dt: float = 1.0/fps
		for selection in ["oath_oathkeepers_exchange","oath_silent_draw","oath_silent_draw_charged","oath_vow_piercer","oath_wind_cleaving_oath","oath_standard_of_ruin","oath_fivefold_gale","oath_storm_spear_verdict","oath_storm_spear_verdict@low","oath_last_breath_reprise"]:
			var id: String = selection.split("@")[0]
			var low: bool = "@low" in selection
			boss.reset_for_practice()
			player.reset_for_practice()
			boss.hearts = 1 if BossMoveCatalog.MOVES[id].phase == 2 else 3
			boss.hp = boss.max_hp*(.30 if id=="oath_last_breath_reprise" or low else 1)
			boss.max_posture = 100000
			boss.position = Vector3(0,.1,0)
			boss.visual.rotation.y = 0
			player.position = Vector3(0,.1,-2.3 if id=="oath_oathkeepers_exchange" else -3.0)
			player.visual.rotation.y = PI
			player.max_hp = 100000
			player.hp = player.max_hp
			player.max_posture = 100000
			boss.ai_attack_step = 5
			boss.move_sequence.special_ticket = 5
			boss.journal.events.clear()
			var started := boss.journal.elapsed
			assert(boss.move_sequence.begin(id))
			var captured := false
			var ticks := 0
			var requested_guard := -1
			while boss.move_sequence.active_id!="" and ticks<fps*8:
				if id=="oath_oathkeepers_exchange":
					var resolved := boss.journal.events.filter(func(e):return e.action=="oath_contact").size()
					var recipe_steps: Array = BossMoveCatalog.MOVES[id].steps
					if resolved<recipe_steps.size() and ticks*dt>=float(recipe_steps[resolved].impact)-.12:
						if requested_guard!=resolved:
							player.end_guard()
							requested_guard = resolved
						player.begin_guard()
					player._physics_process(dt)
				boss._physics_process(dt)
				boss.anim_player.advance(dt)
				if is_instance_valid(boss.move_sequence.effects):
					boss.move_sequence.effects.set_physics_process(false)
					boss.move_sequence.effects._physics_process(dt)
				await process_frame
				scene.update_combat_panels(dt)
				scene.update_peril_warning(dt)
				scene.update_camera(dt)
				var contacts := boss.journal.events.filter(func(e):return e.action in ["oath_contact","projectile_spawn","move_effect_hit"])
				if not captured and contacts.size()>0:
					await capture(id+("_storm" if low else "")+"-"+str(fps)+"fps")
					captured = true
				ticks += 1
			evidence.append({"move":id,"storm_tier":low,"fps":fps,"ticks":ticks,"captured":captured,"simulation_seconds":boss.journal.elapsed-started,"events":boss.journal.events.duplicate(true)})
			assert(captured,id+" produced a contact/shot for review")
	var file := FileAccess.open("res://docs/isshin/rendered_event_review.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"godot":Engine.get_version_info().string,"scope":"Rendered Stage 54 simulation, fixed 30/60 Hz; not Android profiling or extracted frame data","runs":evidence},"\t"))
	file.close()
	scene.queue_free()
	await process_frame
	print("PASS rendered Stage 54: sword, draw, thrust, wind, polearm, five shots, lane and low-vitality signature at 30/60 Hz")
	quit()
