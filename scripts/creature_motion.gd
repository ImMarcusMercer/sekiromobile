class_name CreatureMotion
extends Node

var actor: Fighter
var body: Node3D
var hound := true
var phase := 0.0
var parts: Array[Dictionary] = []

func setup(owner_: Fighter, model: Node3D, is_hound: bool) -> void:
	actor = owner_
	body = model
	hound = is_hound
	for part in body.get_children():
		if part is Node3D: parts.append({"node": part, "rest": part.transform})

func _process(delta: float) -> void:
	if not is_instance_valid(actor): return
	var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	var amount := clampf(speed / Fighter.MOVE_SPEED, 0.0, 1.0)
	phase += minf(delta, 0.05) * (3.0 + speed * 2.0)
	var clip := actor.anim_player.assigned_animation
	var progress := clampf(actor.anim_player.current_animation_position / maxf(actor.anim_player.current_animation_length, 0.001), 0.0, 1.0)
	var strike := sin(progress * PI) if actor.attack_left > 0 else 0.0
	var stagger := clip in ["stagger", "deathblow_victim"]
	for entry in parts:
		var part: Node3D = entry.node
		var rest: Transform3D = entry.rest
		var pose := rest
		var label_ := str(part.name)
		if label_.begins_with("Leg"):
			var offset := (PI if rest.origin.x > 0 else 0.0) + (PI if hound and rest.origin.z > 0 else 0.0)
			var step := sin(phase + offset)
			pose.origin.y += maxf(0.0, step) * 0.12 * amount
			pose.origin.z += step * 0.13 * amount
			pose.basis = Basis(Vector3.RIGHT, step * 0.25 * amount) * rest.basis
		elif label_.begins_with("Wing"):
			var side := signf(rest.origin.x)
			pose.basis = Basis(Vector3.FORWARD, side * (0.12 + strike * 0.65 + sin(phase * 2.0) * amount * 0.18)) * rest.basis
		elif label_.begins_with("Tail"):
			pose.basis = Basis(Vector3.UP, sin(phase * 0.5) * (0.07 + amount * 0.12)) * rest.basis
		else:
			pose.origin.y += sin(phase * 2.0) * 0.018 * amount
			if label_ in ["Head", "Muzzle"] or label_.begins_with("Eye") or label_.begins_with("Ear") or label_ == "Comb":
				pose.origin.z -= strike * (0.15 if hound else 0.22)
				pose.origin.y -= strike * (0.06 if hound else 0.15)
		if stagger:
			var collapse := smoothstep(0.0, 0.20, progress)
			if label_.begins_with("Leg"):
				pose.basis = Basis(Vector3.RIGHT, collapse * (0.75 if rest.origin.z < 0 else -0.75)) * rest.basis
				pose.origin.y -= 0.06 * collapse
			else: pose.origin.y -= 0.17 * collapse
		part.transform = part.transform.interpolate_with(pose, 1.0 - exp(-18.0 * minf(delta, 0.05)))
