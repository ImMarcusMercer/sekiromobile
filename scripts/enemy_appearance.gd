class_name EnemyAppearance
extends RefCounted

static func configure(fighter: Fighter, style: String) -> void:
	if style == "oath":
		fighter.lightning.install()
		preload("res://scripts/oath_equipment.gd").ensure(fighter)
		preload("res://scripts/oath_animations.gd").install(fighter)
	if style not in ["hound", "rooster"]:
		fighter.base_character.set_coat_tint(Color("#53445f") if style in ["shinobi", "illusion", "mist"] else (Color("#6b413a") if style in EnemyBrain.BOSSES else Color("#58696d")))
	if style not in ["hound", "rooster"]: BossWardrobe.apply(fighter, style)
	if style in ["hound", "rooster"]:
		fighter.base_character.pose_driver.active = false
		for child in fighter.visual.get_children():
			if child is Node3D: child.visible = false
		var body := Node3D.new()
		body.name = "Creature"
		fighter.visual.add_child(body)
		var hound := style == "hound"
		var color := Color("#635249") if hound else Color("#ba8a54")
		fighter.part(body, "Body", Vector3(0.6, 0.45, 1.05) if hound else Vector3(0.65, 0.65, 0.7), Vector3(0, 0.65, 0), color)
		fighter.part(body, "Head", Vector3(0.4, 0.35, 0.5), Vector3(0, 0.9, -0.6), color)
		fighter.part(body, "Muzzle", Vector3(0.3, 0.2, 0.35) if hound else Vector3(0.18, 0.16, 0.35), Vector3(0, 0.85, -0.9), Color("#d0b88b"))
		for x in [-0.22, 0.22]:
			fighter.part(body, "Eye", Vector3(0.07, 0.07, 0.1), Vector3(x, 0.97, -0.77), Color("#eccc6c"))
			for z in ([-0.35, 0.35] if hound else [0.1]): fighter.part(body, "Leg", Vector3(0.14, 0.45, 0.15), Vector3(x, 0.23, z), color)
		if hound:
			for x in [-0.16, 0.16]: fighter.part(body, "Ear", Vector3(0.15, 0.3, 0.16), Vector3(x, 1.16, -0.5), color)
			fighter.part(body, "Tail", Vector3(0.16, 0.2, 0.65), Vector3(0, 0.9, 0.7), color)
		else:
			for side in [-1.0, 1.0]: fighter.part(body, "Wing", Vector3(0.16, 0.38, 0.50), Vector3(side * 0.35, 0.65, 0.02), color)
			fighter.part(body, "Comb", Vector3(0.1, 0.22, 0.35), Vector3(0, 1.15, -0.6), Color("#b53d38"))
			fighter.part(body, "Tail", Vector3(0.22, 0.8, 0.22), Vector3(0, 0.95, 0.45), Color("#344d50"))
		for part in body.get_children():
			if not part is MeshInstance3D: continue
			var dimensions: Vector3 = part.mesh.get_aabb().size * part.scale
			var smooth := SphereMesh.new()
			smooth.radius = 0.5
			smooth.height = 1
			smooth.radial_segments = 20
			smooth.rings = 12
			part.mesh = smooth
			part.scale = dimensions
		var motion := CreatureMotion.new()
		body.add_child(motion)
		motion.setup(fighter, body, hound)
		for clip_name in fighter.anim_player.get_animation_list():
			var clip := fighter.anim_player.get_animation(clip_name)
			if clip_name == "stagger":
				fighter.animation_track(clip, "Creature:scale", [[0, Vector3.ONE], [clip.length, Vector3.ONE]])
			else: fighter.animation_track(clip, "Creature:scale", [[0, Vector3.ONE], [clip.length, Vector3.ONE]])
		var capsule := fighter.hurt_volume.get_child(0).shape as CapsuleShape3D
		capsule.height = 1.25
		capsule.radius = 0.32
		fighter.hurt_volume.position.y = 0.625
	if style == "dragon":
		fighter.base_character.pose_driver.active = false
		for child in fighter.visual.get_children():
			if child is Node3D: child.visible = false
		var dragon := DragonVisual.new()
		dragon.name = "SkyDragon"
		dragon.actor = fighter
		fighter.visual.add_child(dragon)
		var capsule := fighter.hurt_volume.get_child(0).shape as CapsuleShape3D
		capsule.height = 2.4
		capsule.radius = 0.65
		fighter.hurt_volume.position.y = 1.2
	if style == "colossus":
		fighter.visual.scale = Vector3.ONE * 1.4
		var capsule := fighter.hurt_volume.get_child(0).shape as CapsuleShape3D
		capsule.height = 2.8
		capsule.radius = 0.6
		fighter.hurt_volume.position.y = 1.4
	if style in ["hound", "rooster", "colossus", "dragon"]:
		var hurt := fighter.hurt_volume.get_child(0).shape as CapsuleShape3D
		for child in fighter.get_children():
			if child is CollisionShape3D and child.shape is CapsuleShape3D:
				(child.shape as CapsuleShape3D).radius = hurt.radius
				(child.shape as CapsuleShape3D).height = hurt.height
				child.position.y = hurt.height * 0.5
	preload("res://scripts/boss_models/registry.gd").apply(fighter)
