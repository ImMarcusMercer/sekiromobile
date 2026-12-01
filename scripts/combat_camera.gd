class_name CombatCamera
extends RefCounted

static func obstruction(space: PhysicsDirectSpaceState3D, ray: PhysicsRayQueryParameters3D) -> Dictionary:
	# Safety volumes stop fighters, but have no visible surface for the camera.
	# Continue the query so real scenery behind a safety volume still blocks it.
	while true:
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or not hit.collider.get_meta("fall_protection", false): return hit
		var excluded := ray.exclude
		excluded.append(hit.rid)
		ray.exclude = excluded
	return {}

static func update(scene: Node3D, delta: float) -> void:
	var forward: Vector3 = scene.enemy.global_position - scene.player.global_position
	forward.y = 0.0
	if forward.length_squared() < 0.01: forward = -scene.player.visual.global_basis.z
	forward = forward.normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var creature: bool = scene.enemy.ai_style in ["hound", "rooster"]
	var execution_cue: bool = scene.enemy.deathblow_available()
	var shoulder: float = -3.0 if execution_cue else (1.4 if creature else 0.55)
	var desired: Vector3 = scene.player.global_position - forward * float(GamePreferences.current().data.camera_distance) + right * shoulder + Vector3.UP * 3.35
	var focus: Vector3 = scene.player.global_position.lerp(scene.enemy.global_position, 0.65) + Vector3.UP * 1.2 if execution_cue else scene.player.global_position + Vector3.UP * (1.25 if creature else 1.5) + forward * 2.0
	var clip := str(scene.enemy.anim_player.assigned_animation)
	if scene.lock_on and not execution_cue and scene.enemy.ai_style == "oath" and (scene.enemy.phase_transition_left > 0 or "storm_spear" in clip or "leaping_standard" in clip):
		# Keep the raised polearm and the ground lane in the same locked view.
		desired += Vector3.UP*.4-forward*.8
		focus += Vector3.UP*.7
	if not scene.lock_on:
		focus = scene.player.global_position + Vector3.UP * 1.5
		var orbit: Vector3 = Vector3(sin(scene.camera_yaw) * cos(scene.camera_pitch), sin(scene.camera_pitch), cos(scene.camera_yaw) * cos(scene.camera_pitch))
		desired = focus + orbit * float(GamePreferences.current().data.camera_distance)
	# Pull in at visible scenery while allowing invisible safety walls through.
	var ray := PhysicsRayQueryParameters3D.create(scene.player.global_position + Vector3.UP * 1.8, desired)
	ray.exclude = [scene.player.get_rid(), scene.enemy.get_rid()]
	var hit := obstruction(scene.get_world_3d().direct_space_state, ray)
	if not hit.is_empty(): desired = hit.position + hit.normal * 0.25
	scene.camera.global_position = desired if delta == 0.0 else scene.camera.global_position.lerp(desired, 1.0 - exp(-8.0 * delta))
	scene.camera.look_at(focus)
	var desired_roll: float = deg_to_rad(-4.5) if scene.lock_on and scene.enemy.deathblow_available() and not GamePreferences.current().data.reduced_motion else 0.0
	scene.deathblow_roll = desired_roll if delta == 0 else lerpf(scene.deathblow_roll, desired_roll, 1.0 - exp(-8 * delta))
	scene.camera.rotate_object_local(Vector3.BACK, scene.deathblow_roll)

