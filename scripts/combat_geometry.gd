class_name CombatGeometry
extends RefCounted

# Authoritative overlap: hurt capsule against an oriented box or radial cylinder.
# The corresponding Area3Ds expose these same volumes in Godot's debug view.
static func overlaps(attacker: Fighter, victim: Fighter, profile: Dictionary) -> bool:
	var height := float(profile.get("height", 1.15))
	var thickness := float(profile.get("thickness", 1.5))
	var reach := float(profile.reach)
	var width := float(profile.get("width", 1.7))
	var frame := Transform3D(attacker.visual.global_basis.orthonormalized(), attacker.global_position)
	var radial := bool(profile.get("radial", false))
	var center_z := 0.0 if radial else -reach * 0.5
	var center := frame * Vector3(0, height, center_z)
	attacker.hit_volume.global_transform = Transform3D(frame.basis, center)
	if radial:
		if not attacker.hit_shape.shape is CylinderShape3D: attacker.hit_shape.shape = CylinderShape3D.new()
		(attacker.hit_shape.shape as CylinderShape3D).radius = reach
		(attacker.hit_shape.shape as CylinderShape3D).height = thickness
	else:
		if not attacker.hit_shape.shape is BoxShape3D: attacker.hit_shape.shape = BoxShape3D.new()
		(attacker.hit_shape.shape as BoxShape3D).size = Vector3(width, thickness, reach)
	var local := frame.affine_inverse() * victim.hurt_volume.global_position
	var hurt := victim.hurt_volume.get_child(0).shape as CapsuleShape3D
	var hurt_scale := victim.hurt_volume.global_basis.get_scale()
	var radius := hurt.radius * maxf(hurt_scale.x, hurt_scale.z)
	var segment := maxf(0.0, hurt.height * hurt_scale.y * 0.5 - radius)
	var half := Vector3(width * 0.5, thickness * 0.5, reach * 0.5)
	local -= Vector3(0, height, center_z)
	var dx := maxf(absf(local.x) - half.x, 0.0)
	var dz := maxf(absf(local.z) - half.z, 0.0)
	var dy := maxf(absf(local.y) - segment - half.y, 0.0)
	if radial:
		var horizontal := maxf(Vector2(local.x, local.z).length() - reach, 0.0)
		if Vector2(horizontal, dy).length_squared() > radius * radius: return false
	elif Vector3(dx, dy, dz).length_squared() > radius * radius: return false
	# Walls and arena props can block a strike.
	var ray := PhysicsRayQueryParameters3D.create(attacker.global_position + Vector3.UP * height, victim.hurt_volume.global_position, 1)
	ray.exclude = [attacker.get_rid(), victim.get_rid()]
	return attacker.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
