class_name BaseCharacterVisual
extends Node3D

const MALE = preload("res://assets/characters/universal_base/base_male.tscn")
const FEMALE = preload("res://assets/characters/universal_base/base_female.tscn")
const SCABBARD = preload("res://assets/weapons/scabbard.tscn")
var skeleton: Skeleton3D
var pose_driver: BaseCharacterPose
var body_scale := 1.0
var garments: MeshInstance3D

func setup(fighter: Fighter, variant: String) -> void:
	name = "BaseCharacter"
	var model: Node3D = (FEMALE if variant == "female" else MALE).instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var bounds := AABB()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		bounds = bounds.merge(mesh.get_aabb())
	body_scale = 2.4 / bounds.size.y
	model.scale = Vector3.ONE * body_scale
	model.rotation.y = PI
	model.position.y = -bounds.position.y * body_scale
	# Accessories and future outfits are independent of the supplied body scene.
	var outfits := Node3D.new()
	outfits.name = "Clothing"
	add_child(outfits)
	var outfit: Node3D = load("res://assets/characters/clothing/shinobi/shinobi_" + variant + ".tscn").instantiate()
	outfits.add_child(outfit)
	garments = outfit.get_node("Garments")
	garments.global_transform = skeleton.global_transform
	garments.skeleton = garments.get_path_to(skeleton)
	if not fighter.is_player: set_coat_tint(Color("#58696d"))
	if fighter.get_meta("preview_iron_reed_coat", false):
		preload("res://scripts/iron_reed_outfit.gd").apply(self, variant, outfit)
	var hand := socket("KatanaHand", "hand_r")
	var mount := Node3D.new()
	mount.name = "KatanaMount"
	mount.transform = Transform3D(BaseCharacterPose.RIGHT_GRIP.inverse().scaled(Vector3.ONE / body_scale), BaseCharacterPose.PALM)
	hand.add_child(mount)
	fighter.katana_model = Fighter.KATANA.instantiate()
	fighter.katana_model.name = "ImportedKatana"
	fighter.katana_model.rotation = Vector3(0, deg_to_rad(70), PI * 0.5)
	fighter.katana_model.scale = Vector3.ONE * 1.6
	# Source mesh runs along +X and has an offset root. Center the wrapped grip
	# in the palm after rotating it to the combat controls' +Y blade axis.
	fighter.katana_model.position = Vector3(0.02, 0.56, -0.055)
	mount.add_child(fighter.katana_model)
	for mesh in fighter.katana_model.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var material: Material = mesh.get_active_material(surface)
			if material is StandardMaterial3D:
				var steel: StandardMaterial3D = material.duplicate()
				steel.metallic = 0.68
				steel.roughness = 0.24
				steel.clearcoat_enabled = true
				steel.clearcoat = 0.35
				steel.clearcoat_roughness = 0.2
				mesh.set_surface_override_material(surface, steel)
	var back := socket("ScabbardBack", "spine_03")
	var scabbard := SCABBARD.instantiate() as Node3D
	back.add_child(scabbard)
	var rest_world := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("spine_03"))
	var desired := fighter.visual.global_transform * Transform3D(Basis(Vector3.BACK, deg_to_rad(-31)), Vector3(-0.32, 1.42, 0.29))
	scabbard.transform = rest_world.affine_inverse() * desired
	var left_hand := socket("FlaskHand", "hand_l")
	var flask_mount := Node3D.new()
	flask_mount.transform = Transform3D(BaseCharacterPose.LEFT_GRIP.inverse().scaled(Vector3.ONE / body_scale), BaseCharacterPose.PALM)
	left_hand.add_child(flask_mount)
	fighter.flask_model = MeshInstance3D.new()
	fighter.flask_model.name = "VitalityFlask"
	var flask := CylinderMesh.new()
	flask.top_radius = 0.08
	flask.bottom_radius = 0.13
	flask.height = 0.25
	fighter.flask_model.mesh = flask
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("#568a6f")
	fighter.flask_model.material_override = green
	flask_mount.add_child(fighter.flask_model)
	fighter.flask_model.hide()
	var head := socket("HairHead", "Head")
	var hair_path := "res://assets/characters/universal_base/hair/Hair_Long.gltf" if variant == "female" else "res://assets/characters/universal_base/hair/Hair_SimpleParted.gltf"
	var hair := load(hair_path).instantiate() as Node3D
	head.add_child(hair)
	hair.transform = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).affine_inverse()
	for node in hair.find_children("*", "MeshInstance3D", true, false) + model.find_children("Eyebrows", "MeshInstance3D", true, false):
		for surface in range(node.mesh.get_surface_count()):
			var original: Material = node.get_active_material(surface)
			if original is StandardMaterial3D:
				var dark := original.duplicate() as StandardMaterial3D
				dark.albedo_color = Color("#292620") if fighter.is_player else Color("#4b4540")
				node.set_surface_override_material(surface, dark)
	if fighter.is_player and variant == "male": head.add_child(load("res://assets/characters/clothing/shinobi/topknot.tscn").instantiate())
	var underrobe := MeshInstance3D.new()
	underrobe.name = "InnerRobe"
	underrobe.mesh = load("res://assets/characters/clothing/shinobi/"+variant+"_underrobe.res")
	underrobe.skin = garments.skin
	outfit.add_child(underrobe)
	underrobe.global_transform = skeleton.global_transform
	underrobe.skeleton = underrobe.get_path_to(skeleton)
	if fighter.get_meta("preview_iron_reed_coat", false): underrobe.hide()
	var details := preload("res://assets/characters/clothing/shinobi/layered_details.tscn").instantiate()
	outfit.add_child(details)
	details.setup(self, fighter)
	var secondary := SecondaryMotion.new()
	secondary.name = "SecondaryMotion"
	add_child(secondary)
	secondary.setup(fighter)
	secondary.add_part(scabbard, 0.24)
	if head.has_node("TiedTopknot"): secondary.add_part(head.get_node("TiedTopknot"), 0.18)
	for sash in details.hanging: secondary.add_part(sash, 0.65)
	details.set_process(false)
	var trail := WeaponTrail.new()
	fighter.add_child(trail)
	trail.setup(fighter)
	pose_driver = BaseCharacterPose.new()
	pose_driver.name = "CombatPose"
	skeleton.add_child(pose_driver)
	pose_driver.setup(fighter, skeleton)
	if fighter.base_character_model == "samurai" and not NetworkManager.current().cli_server:
		preload("res://scripts/samurai_base.gd").apply(fighter)
	if fighter.get_meta("preview_iron_reed_armor", false):
		var armor_fit := preload("res://scripts/shoulder_armor_fit.gd").new()
		armor_fit.name = "ShoulderArmorFit"
		skeleton.add_child(armor_fit)
		armor_fit.setup(skeleton)

func socket(label: String, bone: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = label
	attachment.bone_name = bone
	skeleton.add_child(attachment, true)
	return attachment

func set_coat_tint(tint: Color) -> void:
	var samurai := get_node_or_null("SamuraiSecondBase")
	if samurai != null: samurai.apply_outfit_tint(tint)
	for surface in range(garments.mesh.get_surface_count()):
		if garments.mesh.surface_get_name(surface) in ["Coat", "Sleeves", "SplitCoatTails"]:
			var mat := garments.mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
			mat.albedo_color = tint
			garments.set_surface_override_material(surface, mat)

