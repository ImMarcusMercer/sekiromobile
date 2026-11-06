# Run: godot --headless --path . --script res://tests/peril_warning_smoke.gd
extends SceneTree

func _initialize() -> void:
	create_timer(10).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.enemy.set_physics_process(false)
	root.get_node("CombatSound").effects_enabled = false
	await process_frame
	assert(not scene.peril_indicator.visible)
	assert(scene.peril_symbol.text == "\u5371")
	assert(scene.peril_symbol.get_theme_font("font").has_char(0x5371))
	scene.enemy.start_attack("thrust")
	assert(scene.peril_indicator.visible)
	assert(scene.peril_symbol.text == CombatRules.warning_glyph("THRUST"))
	assert(scene.threat_label.text.contains("THRUST") and scene.threat_label.text.begins_with("PREPARING"))
	var first_position: Vector2 = scene.peril_indicator.position
	scene.enemy.position.x += 2.0
	scene.update_peril_warning(0.1)
	assert(scene.peril_indicator.position != first_position)
	scene.enemy.clear_actions()
	scene.update_peril_warning(0.01)
	assert(not scene.peril_indicator.visible)
	scene.enemy.reset_for_practice()
	scene.enemy.start_attack("spin")
	assert(scene.peril_indicator.visible)
	assert(scene.threat_label.text == "PREPARING / SPIN / GUARD OR DEFLECT")
	scene.enemy.attack_done = true
	scene.update_peril_warning(0.01)
	assert(not scene.peril_indicator.visible)
	scene.enemy.reset_for_practice()
	scene.enemy.start_attack("heavy")
	assert(not scene.peril_indicator.visible)
	scene.enemy.clear_actions()
	scene.enemy.start_attack("thrust")
	assert(scene.peril_indicator.visible)
	scene.enemy.begin_stagger()
	scene.update_peril_warning(0.01)
	assert(not scene.peril_indicator.visible)
	scene.switch_arena()
	scene.enemy.start_attack("thrust")
	assert(scene.peril_indicator.visible)
	scene.switch_arena()
	assert(not scene.peril_indicator.visible and scene.threat_label.text.is_empty())
	# Countering the attack clears the warning before the recovery animation.
	scene.player.position = Vector3(0, 0.1, 0)
	scene.enemy.position = Vector3(0, 0.1, -2)
	scene.player.visual.rotation.y = 0
	scene.enemy.visual.rotation.y = PI
	scene.enemy.start_attack("thrust")
	scene.player.start_dash()
	scene.enemy.resolve_attack()
	scene.update_peril_warning(0.01)
	assert(not scene.peril_indicator.visible)
	scene.switch_arena()
	scene.enemy.start_attack("thrust")
	scene.enemy.global_position = scene.camera.global_position + scene.camera.global_basis.z * 5
	scene.update_peril_warning(0.01)
	assert(not scene.peril_indicator.visible)
	print("PASS: bundled kanji glyph, thrust/spin warnings, enemy tracking, ordinary attack exclusion, impact/counter/stagger/reset cleanup, off-camera hiding")
	scene.queue_free()
	await process_frame
	quit()
