# Run: godot --headless --path . --script res://tests/attack_dash_smoke.gd
extends SceneTree

var scene: Node3D
var fighter: Fighter
var foe: Fighter
var results: Array[String] = []

func _initialize() -> void:
	create_timer(15).timeout.connect(func(): quit(1))
	call_deferred("check")

func reset_pair() -> void:
	fighter.reset_for_practice()
	foe.reset_for_practice()
	fighter.global_position = Vector3(0, 0.1, 0)
	foe.global_position = Vector3(0, 0.1, -2)
	fighter.visual.rotation.y = 0
	foe.visual.rotation.y = PI
	results.clear()

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	# This test manually simulates many physics steps in a single callback.
	# Real-time audio mixing and event playback are checked in audio_smoke.gd.
	root.get_node("CombatSound").effects_enabled = false
	fighter = scene.player
	foe = scene.enemy
	fighter.set_physics_process(false)
	foe.set_physics_process(false)
	foe.struck.connect(func(_victim: Fighter, result: String): results.append(result))
	await physics_frame
	reset_pair()
	assert(fighter.katana_model.get_child_count() > 0)
	assert(fighter.sword_pivot.get_node_or_null("SteelBlade") == null)
	# Taps are quick, lower-damage slashes; buffered taps alternate the diagonal.
	fighter.begin_light_input()
	fighter.release_light_input()
	assert(fighter.attack_kind == "light")
	fighter._physics_process(0.17)
	assert(foe.hp == CombatRules.MAX_HP)
	fighter._physics_process(0.02)
	assert(foe.hp <= 984 and foe.hp >= 978)
	fighter.begin_light_input()
	fighter.release_light_input()
	assert(fighter.queued_attack == "light")
	fighter._physics_process(0.16)
	assert(fighter.attack_kind == "light_reverse" and not fighter.attack_done)
	reset_pair()
	# Holding produces one straight thrust, without a preliminary slash or release slash.
	fighter.begin_light_input()
	fighter._physics_process(0.29)
	assert(fighter.light_pending and foe.hp == CombatRules.MAX_HP)
	fighter._physics_process(0.02)
	assert(fighter.attack_kind == "thrust" and not fighter.light_pending)
	fighter._physics_process(0.31)
	assert(foe.hp <= 956 and foe.hp >= 940)
	fighter._physics_process(0.4)
	fighter.release_light_input()
	assert(fighter.attack_left == 0.0 and fighter.queued_attack.is_empty())
	for entry in [[Vector2.RIGHT, "spin"], [Vector2(0, -1), "advancing"], [Vector2(0, 1), "retreat"]]:
		reset_pair()
		fighter.move_axis = entry[0]
		fighter.start_attack("light")
		assert(fighter.attack_kind == entry[1])
	reset_pair()
	fighter.start_attack("heavy")
	assert(is_equal_approx(fighter.attack_left, 0.87 / 1.08))
	assert(is_equal_approx(fighter.anim_player.get_animation("heavy").length, fighter.attack_left))
	reset_pair()
	fighter.begin_light_input()
	fighter.start_attack("heavy")
	fighter.release_light_input()
	assert(fighter.attack_kind == "heavy" and fighter.queued_attack.is_empty())
	# A neutral dash follows facing and can counter a real incoming thrust.
	reset_pair()
	foe.start_attack("thrust")
	assert(fighter.start_dash())
	assert(fighter.dash_direction.dot(Vector3.FORWARD) > 0.99)
	assert(not fighter.start_dash())
	foe.resolve_attack()
	assert(results == ["MIKIRI"])
	assert(fighter.hp == CombatRules.MAX_HP and foe.posture == 260.0)
	assert(foe.attack_done and foe.attack_left == 0.0)
	assert(fighter.anim_player.current_animation == "mikiri")
	# Exercise the scheduled impact after the player moves into the thrust.
	reset_pair()
	foe.global_position.z = -2.5
	foe.start_attack("thrust")
	foe._physics_process(CombatRules.PERIL_WINDUP + 0.33)
	assert(fighter.start_dash())
	for frame in range(18):
		fighter._physics_process(1.0 / 60.0)
		foe._physics_process(1.0 / 60.0)
	assert("MIKIRI" in results and fighter.hp == CombatRules.MAX_HP, "results=%s hp=%s player=%s foe=%s impact=%s mikiri=%s" % [results, fighter.hp, fighter.position, foe.position, foe.attack_impact_left, fighter.mikiri_left])
	# Side dashes evade but never counter; an expired or rear-facing window fails.
	reset_pair()
	assert(fighter.start_dash(Vector2.RIGHT))
	assert(fighter.dash_direction.dot(Vector3.RIGHT) > 0.99 and fighter.mikiri_left == 0.0)
	foe.start_attack("thrust")
	foe.resolve_attack()
	assert(results == ["DODGE"] and foe.posture == 0.0)
	reset_pair()
	fighter.start_dash()
	fighter.dash_left = 0.0
	fighter.mikiri_left = 0.0
	foe.start_attack("thrust")
	foe.resolve_attack()
	assert(results == ["HIT"] and fighter.hp < CombatRules.MAX_HP)
	reset_pair()
	fighter.visual.rotation.y = PI
	fighter.start_dash()
	foe.start_attack("thrust")
	foe.resolve_attack()
	assert(results == ["HIT"])
	# A counter can break enemy posture, while stagger forbids dashing.
	reset_pair()
	foe.posture = 600
	fighter.start_dash()
	foe.start_attack("thrust")
	foe.resolve_attack()
	assert(foe.stagger_left > 0.0)
	assert(not foe.start_dash())
	assert(scene.find_children("ClashParticles", "CPUParticles3D", true, false).size() > 0)
	scene.switch_arena()
	assert(fighter.dash_left == 0.0 and fighter.mikiri_left == 0.0 and not fighter.light_pending)
	fighter.begin_light_input()
	fighter.cancel_light_input()
	fighter.release_light_input()
	assert(fighter.attack_left == 0.0)
	print("PASS: katana asset, tap/combo/hold attacks, movement variants, heavy 1.08x speed, directional dash, Mikiri timing/facing, counter stagger, particles, reset")
	scene.queue_free()
	await process_frame
	# Allow the audio mixer to release stopped playback buffers before process exit.
	await create_timer(0.12).timeout
	quit()
