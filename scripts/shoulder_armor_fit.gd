extends SkeletonModifier3D

# Shoulder shells follow the humerus swing without inheriting its axial twist.
# A rigid hand-driven bone rotation can turn an open shell into the armpit.
var rig: Skeleton3D
var fittings: Array[Dictionary] = []

func setup(source: Skeleton3D) -> void:
	rig = source
	for socket in rig.find_children("IronReedShoulder*", "BoneAttachment3D", false, false):
		var side := 1.0 if socket.bone_name == "upperarm_l" else -1.0
		var upper := rig.find_bone(socket.bone_name)
		var lower := rig.find_bone("lowerarm_l" if side > 0 else "lowerarm_r")
		fittings.append({"socket": socket, "mesh": socket.get_child(0), "upper": upper, "lower": lower,
			"rest": rig.get_bone_global_rest(upper), "side": side,
			"fit": rig.get_bone_global_rest(upper) * socket.get_child(0).transform})

func _process_modification() -> void:
	if rig == null: return
	var chest := rig.get_bone_global_pose(rig.find_bone("spine_03"))
	var chest_rest := rig.get_bone_global_rest(rig.find_bone("spine_03"))
	var torso_up := (chest.basis * chest_rest.basis.inverse() * Vector3.UP).normalized()
	for fitting in fittings:
		var upper := rig.get_bone_global_pose(fitting.upper)
		var lower := rig.get_bone_global_pose(fitting.lower)
		var outward := (lower.origin - upper.origin).normalized()
		var up := torso_up - outward * torso_up.dot(outward)
		if up.length_squared() < 0.01:
			up = Vector3.FORWARD - outward * Vector3.FORWARD.dot(outward)
		up = up.normalized()
		var x_axis: Vector3 = outward * float(fitting.side)
		var frame := Basis(x_axis, up, x_axis.cross(up)).orthonormalized()
		var swing := Transform3D(frame, upper.origin - frame * fitting.rest.origin)
		fitting.mesh.transform = upper.affine_inverse() * swing * fitting.fit
