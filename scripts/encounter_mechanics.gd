class_name EncounterMechanics
extends Node3D

var match_scene: Node3D
var lanterns: Array[MeshInstance3D] = []
var lantern_index := 0
var projectiles: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var clock := 2.0
var second_phase := false
var seal_aura: MeshInstance3D
var lantern_hint: Label3D

func setup(scene: Node3D) -> void:
	match_scene = scene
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
	if lantern_index < lanterns.size():
		lantern_hint.global_position = lanterns[lantern_index].global_position + Vector3.UP * 0.8
		lantern_hint.text = "%d / TOUCH" % (lantern_index + 1)
		for i in range(lanterns.size()): lanterns[i].scale = Vector3.ONE * (1.25 if i == lantern_index else 0.65)
		match_scene.objective_label.text = "KEEPER SEALED / %d of 3\nTouch the numbered gold lanterns to release the keeper. Attacks cannot break the seal." % lantern_index
		var offset := player.global_position - lanterns[lantern_index].global_position
		offset.y = 0
		if offset.length() < 1.25:
			lanterns[lantern_index].hide()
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
	if not match_scene.encounter.get("boss", "").is_empty() and enemy.hearts <= 1 and not second_phase:
		second_phase = true
		enemy.ai_pressure = 0.72
		match_scene._on_item_feedback("PHASE II / " + enemy.name.to_upper())
	clock -= delta
	if clock <= 0:
		clock = 3.0 if second_phase else 4.5
		if enemy.ai_style == "storm": launch_projectile()
		elif enemy.ai_style == "dragon": mark_lightning()
		elif enemy.ai_style == "father" and player.healing_left > 0: enemy.ai_clock = 0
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
			player.receive_attack({"hp": 85.0, "posture": 90.0}, "lightning", enemy)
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
