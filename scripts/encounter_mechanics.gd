class_name EncounterMechanics
extends Node3D

var match_scene: Node3D
var lanterns: Array[MeshInstance3D] = []
var lantern_index := 0
var projectiles: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var bell: MeshInstance3D
var bell_hint: Label3D
var clock := 2.0
var second_phase := false
var seal_aura: MeshInstance3D
var lantern_hint: Label3D

func setup(scene: Node3D) -> void:
	match_scene = scene
	if scene.encounter.get("bell", false):
		bell = MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.3
		mesh.bottom_radius = 0.55
		mesh.height = 0.8
		bell.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#bc8a45")
		material.metallic = 0.7
		bell.material_override = material
		add_child(bell)
		bell.position = Vector3(2.5, 1.1, 1)
		bell_hint = Label3D.new()
		bell_hint.text = "TOUCH BELL / POSTURE SHOCK"
		bell_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bell_hint.position = Vector3(2.5, 2.0, 1)
		add_child(bell_hint)
	if scene.encounter.get("objective", "duel") == "lanterns":
		scene.enemy.combat_locked = true
		scene.enemy.seal_protected = true
		seal_aura = MeshInstance3D.new()
		seal_aura.name = "VisibleLanternSeal"
		var shell := SphereMesh.new()
		shell.radius = 1.05
		shell.height = 2.8
		shell.radial_segments = 24
		shell.rings = 12
		seal_aura.mesh = shell
		var ward := StandardMaterial3D.new()
		ward.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ward.albedo_color = Color(1, 0.72, 0.24, 0.18)
		ward.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		seal_aura.material_override = ward
		add_child(seal_aura)
		seal_aura.global_position = scene.enemy.global_position + Vector3.UP * 1.3
		lantern_hint = Label3D.new()
		lantern_hint.name = "NextLanternHint"
		lantern_hint.font_size = 48
		lantern_hint.pixel_size = 0.008
		lantern_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lantern_hint.modulate = Color("#ffe09a")
		add_child(lantern_hint)
		for point in [Vector3(-3.4, 0.65, 2), Vector3(3.4, 0.65, -1), Vector3(0, 0.65, -6)]:
			var lantern := MeshInstance3D.new()
			var orb := SphereMesh.new()
			orb.radius = 0.4
			orb.height = 0.8
			lantern.mesh = orb
			lantern.position = point
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("#e9be66")
			material.emission_enabled = true
			material.emission = Color("#b68630")
			lantern.material_override = material
			add_child(lantern)
			lanterns.append(lantern)

func _process(delta: float) -> void:
	if match_scene.game_over: return
	var player: Fighter = match_scene.player
	var enemy: Fighter = match_scene.enemy
	if is_instance_valid(bell) and bell.visible and player.global_position.distance_to(bell.global_position) < 1.65:
		bell.hide()
		bell_hint.hide()
		enemy.posture = minf(enemy.max_posture, enemy.posture + enemy.max_posture * 0.3)
		if enemy.posture >= enemy.max_posture: enemy.begin_stagger()
		CombatAudio.play("deflect")
		match_scene._on_item_feedback("BELL RUNG / POSTURE SHOCK")
	if lantern_index < lanterns.size():
		match_scene.objective_label.text = "KEEPER SEALED / %d of 3\nTouch the glowing lanterns in any order. Attacks cannot break the seal." % lantern_index
		for lantern in lanterns:
			if not lantern.visible: continue
			lantern_hint.global_position = lantern.global_position + Vector3.UP * 0.8
			lantern_hint.text = "TOUCH / SEAL"
			lantern.scale = Vector3.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.00314) * 0.15)
			var offset := player.global_position - lantern.global_position
			offset.y = 0
			if offset.length() >= 1.25: continue
			lantern.hide()
			lantern_index += 1
			CombatAudio.play("deflect", -6)
			if lantern_index == lanterns.size():
				enemy.combat_locked = false
				enemy.seal_protected = false
				seal_aura.hide()
				lantern_hint.hide()
				match_scene._on_item_feedback("SEAL BROKEN / KEEPER RELEASED")
				enemy.ai_clock = 1.0
				match_scene.objective_label.text = "SEAL BROKEN / Defeat the keeper."
		return
	if enemy.ai_style=="oath": second_phase = BossMovesets.phase(enemy)==2
	if enemy.ai_style!="oath" and not match_scene.encounter.get("boss", "").is_empty() and enemy.hearts == 1 and not enemy.combat_locked and not match_scene.deathblow_active and not second_phase:
		second_phase = true
		enemy.clear_actions()
		enemy.phase_transition_left = float({"colossus":1.7,"storm":1.4,"memory":1.4,"demon":1.5,"oath":1.75}.get(enemy.ai_style,1.2))
		enemy.anim_player.play("charge", 0.15)
		if enemy.ai_style == "oath":
			preload("res://scripts/oath_equipment.gd").ensure(enemy).start_transition()
		if is_instance_valid(match_scene.dialogue): match_scene.dialogue.cue(enemy.ai_style, "phase", true)
		enemy.ai_pressure = 0.72
		enemy.ai_clock = maxf(enemy.ai_clock, 1.2)
		enemy.ai_defense_left = -1
		enemy.journal.record("boss_phase", {"phase": 2})
		match_scene._on_item_feedback("PHASE II / " + enemy.name.to_upper())
	clock -= delta
	if clock <= 0:
		clock = 3.0 if second_phase else 4.5
		# Named moves now own storm/dragon hazard timing and cleanup.
		if enemy.ai_style == "father" and player.healing_left > 0: enemy.ai_clock = 0
	for i in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[i]
		var old: Vector3 = projectile.mesh.global_position
		var next: Vector3 = old + projectile.velocity * delta
		projectile.life -= delta
		var ray := PhysicsRayQueryParameters3D.create(old, next, 1)
		ray.exclude = [player.get_rid(), enemy.get_rid()]
		var blocked := not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		var segment: Vector3 = Geometry3D.get_closest_point_to_segment(player.global_position + Vector3.UP, old, next)
		var contact := segment.distance_to(player.global_position + Vector3.UP) < 0.65
		if contact and not blocked:
			var result := player.receive_attack({"hp": 45.0, "posture": 55.0}, "wind_bolt", enemy)
			match_scene._on_struck(player, result)
			if result == "DEFLECT":
				enemy.posture = minf(enemy.max_posture, enemy.posture + 100)
				if enemy.posture >= enemy.max_posture: enemy.begin_stagger()
		if blocked or contact or projectile.life <= 0:
			projectile.mesh.queue_free()
			projectiles.remove_at(i)
		else: projectile.mesh.global_position = next
	for i in range(hazards.size() - 1, -1, -1):
		var hazard: Dictionary = hazards[i]
		hazard.time -= delta
		if hazard.time > 0: continue
		var offset: Vector3 = player.global_position - hazard.mesh.global_position
		if Vector2(offset.x, offset.z).length() < 1.9 and offset.y < 1.0:
			var damage := CombatRules.roll_damage({"hp_min":85.0,"hp_max":85.0,"posture_min":90.0,"posture_max":90.0},enemy.rng,"lightning",not enemy.is_player)
			player.receive_attack(damage, "lightning", enemy)
		CombatEffects.lightning_strike(self, hazard.mesh.global_position)
		CombatEffects.burst(self, hazard.mesh.global_position + Vector3.UP, "DEFLECT")
		hazard.mesh.queue_free()
		hazards.remove_at(i)

func launch_projectile() -> void:
	var mesh := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.18
	shape.height = 0.36
	mesh.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#8edce8")
	material.emission_enabled = true
	material.emission = Color("#77bccc")
	mesh.material_override = material
	add_child(mesh)
	mesh.global_position = match_scene.enemy.global_position + Vector3.UP * 1.2
	var direction: Vector3 = (match_scene.player.global_position + Vector3.UP - mesh.global_position).normalized()
	projectiles.append({"mesh": mesh, "velocity": direction * 7, "life": 4.0})
	match_scene._on_item_feedback("WIND BOLT / DEFLECT OR DODGE")

func mark_lightning() -> void:
	CombatEffects.weapon_glint(match_scene.enemy.katana_model)
	var mesh := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 1.9
	shape.bottom_radius = 1.9
	shape.height = 0.035
	mesh.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#e66a44")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = material
	add_child(mesh)
	mesh.global_position = match_scene.player.global_position
	mesh.global_position.y = 0.04
	hazards.append({"mesh": mesh, "time": 0.9})
	match_scene._on_item_feedback("LIGHTNING / LEAVE THE RED CIRCLE OR JUMP")
