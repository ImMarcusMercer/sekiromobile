extends Node3D

const VARIANTS = preload("res://scenes/visual_tests/asset_variants.gd")
var player: Fighter
var enemy: Fighter
var adapter: Node
var camera: Camera3D
var caption: Label

func make_actor(pilot: bool, position_: Vector3) -> Fighter:
	var actor := Fighter.new()
	actor.is_player = not pilot
	actor.use_profile_character = false
	actor.base_character_model = "original"
	actor.ai_style = "training"
	add_child(actor)
	actor.position = position_
	actor.set_physics_process(false)
	actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if pilot:
		actor.ai_style = "guardian"
		EnemyAppearance.configure(actor,"guardian")
		var skin = preload("res://scenes/visual_tests/bridge_pilot_skin.gd").new()
		skin.pilot_scene = load(VARIANTS.resolve("low"))
		skin.name = "PilotBridgeSkin"
		actor.base_character.add_child(skin); skin.setup(actor)
		adapter = skin
		actor.ai_style = "training"
	return actor

func _ready() -> void:
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var shape := BoxShape3D.new(); shape.size = Vector3(80,1,80)
	var collision := CollisionShape3D.new(); collision.shape = shape; floor_.add_child(collision)
	var mesh := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = shape.size; mesh.mesh = box
	var material := StandardMaterial3D.new(); material.albedo_color = Color("303a43"); material.roughness = .9
	mesh.material_override = material; floor_.add_child(mesh); add_child(floor_)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("242d37")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("cbd2dd")
	environment.environment.ambient_light_energy = .75; add_child(environment)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-40,-30,0); light.light_energy = 1.8; light.shadow_enabled = true; add_child(light)
	var fill := OmniLight3D.new(); fill.position = Vector3(-3,3,1); fill.omni_range = 12; fill.light_energy = 1.4; add_child(fill)
	camera = Camera3D.new(); camera.fov = 40; add_child(camera)
	camera.position = Vector3(-5,3.2,-6); camera.look_at(Vector3(0,1.3,0))
	player = make_actor(false,Vector3(0,.05,2)); enemy = make_actor(true,Vector3(0,.05,0))
	player.opponent = enemy; enemy.opponent = player
	player.hide()
	var layer := CanvasLayer.new(); add_child(layer)
	caption = Label.new(); caption.position = Vector2(25,20); caption.add_theme_font_size_override("font_size",23); layer.add_child(caption)
	caption.text = "Bridge Guardian / staged Low-only / no production promotion"

func step(delta: float) -> void:
	for actor in [player,enemy]:
		actor.anim_player.advance(delta)
		actor.simulate_step(delta)
		if actor.move_sequence != null and is_instance_valid(actor.move_sequence.effects):
			# The harness owns simulation time, including child effect clocks.
			actor.move_sequence.effects.set_physics_process(false)
			actor.move_sequence.effects._physics_process(delta)
		actor.base_character.pose_driver.apply_pose()
	adapter.sync_pose()

func reset_pair(distance := 2.0) -> void:
	player.reset_for_practice(); enemy.reset_for_practice()
	player.position = Vector3(0,.02,distance); enemy.position = Vector3(0,.02,0)
	player.velocity = Vector3.ZERO; enemy.velocity = Vector3.ZERO
	player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
	player.move_axis = Vector2.ZERO; enemy.move_axis = Vector2.ZERO
	enemy.ai_style = "training"; enemy.set_meta("named_move_style","guardian")
	player.training_invulnerable = true
