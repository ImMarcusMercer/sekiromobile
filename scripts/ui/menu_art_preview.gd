extends Node

# A local simulation in the menu's separate World3D. The real Fighter owns
# animation, movement, weapon switching and effect timing. No saved loadout or
# network participant is used by this demonstration.
var menu: Node
var actor: Fighter
var target: Fighter
var art_id := ""
var elapsed := 0.0
var released := false
var finish_requested := false
var completed := false
var started := false
var floor_body: StaticBody3D
var retained_nodes: Array[Node] = []
var origin := Vector3.ZERO
var camera_origin := Vector3.ZERO
var camera_focus := Vector3.ZERO
var orbit := 0.0

func setup(owner_: Node, id: String) -> void:
	menu = owner_; actor = menu.hero; art_id = id; origin = actor.global_position
	# Gameplay keeps Fighter's root unrotated and turns its visual. Transfer
	# the menu's presentation yaw so normal lock-on math remains identical.
	var facing := actor.visual.global_basis.orthonormalized().get_euler()
	actor.rotation = Vector3.ZERO; actor.visual.rotation = facing
	for child in menu.stage_root.get_children(): retained_nodes.append(child)
	floor_body = StaticBody3D.new(); floor_body.name = "ArtPreviewFloor"
	var collision := CollisionShape3D.new(); var shape := BoxShape3D.new()
	shape.size = Vector3(80,.2,80); collision.shape = shape; floor_body.add_child(collision)
	floor_body.position.y = -.1; menu.stage_root.add_child(floor_body)
	# A hidden, non-interactive aim reference lets normal resolve_attack emit
	# its authored effects before its distance check. It is beyond every Art's
	# contact range, has no collisions, and never runs AI or takes a hit.
	target = Fighter.new(); target.name = "ArtPreviewAimReference"
	target.use_profile_character = false; target.ai_style = "training"
	target.combatant_state = CombatantState.private_practice("menu_art_target",1,["","",""],["",""])
	menu.stage_root.add_child(target)
	target.set_physics_process(false); target.process_mode = Node.PROCESS_MODE_DISABLED
	target.collision_layer = 0; target.collision_mask = 0; target.hide()
	target.global_position = origin-actor.visual.global_basis.z*24
	actor.combatant_state = CombatantState.private_practice("menu_art_preview",0,[id,"",""],["",""])
	actor.opponent = target; actor.combat_locked = false; actor.focus = 100
	actor.art_cooldowns.clear(); actor.set_physics_process(true)
	# Wider than the idle portrait: leave room for weapon reach and effects.
	menu.showcase_focus = origin+Vector3(0,1.25,0)
	menu.showcase_camera_origin = menu.showcase_focus+Vector3(1.2,.45,7.6)
	menu.showcase_fov = 42; menu.camera.fov = 42
	camera_origin = menu.showcase_camera_origin; camera_focus = menu.showcase_focus
	started = actor.activate_art(id)
	menu.detail.text = "In-game sequence" if started else "Preview could not start."

func _physics_process(delta: float) -> void:
	if not started or not is_instance_valid(actor) or completed: return
	elapsed += delta
	if art_id == "one_mind":
		if not released and elapsed >= .8:
			released = actor.arsenal.release(0)
			menu.detail.text = "Release: upward dash slash, pause, then rapid cuts"
		if released and not finish_requested and actor.arsenal.elapsed >= PlayerArsenal.ONE_MIND_BURST_END+.25:
			actor.begin_light_input()
			finish_requested = actor.arsenal.finish_queued
			if finish_requested: menu.detail.text = "Buffered attack: sideways dash finisher"
	if elapsed > .6 and not actor.art_preparing and actor.attack_left <= 0 and actor.reversal_left <= 0:
		completed = true; actor.end_guard()
		menu.detail.text = "Preview complete"

func update_camera(delta: float) -> void:
	if not is_instance_valid(actor): return
	var offset := actor.global_position-origin
	var eye := camera_focus+(camera_origin-camera_focus).rotated(Vector3.UP,orbit)
	menu.camera.position = menu.camera.position.lerp(eye+offset,1.0-exp(-10*delta))
	menu.camera.look_at(camera_focus+offset)

func cleanup() -> void:
	set_physics_process(false)
	if is_instance_valid(actor):
		actor.set_physics_process(false); actor.opponent = null; actor.clear_actions(); actor.combat_locked = true
	for child in menu.stage_root.get_children():
		if not retained_nodes.has(child):
			menu.stage_root.remove_child(child); child.queue_free()
