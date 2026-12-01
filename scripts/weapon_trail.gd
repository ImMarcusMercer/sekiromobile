class_name WeaponTrail
extends MeshInstance3D

# World-space samples follow the imported blade, rather than a camera-facing
# slash sticker. Both edges are retained while old samples fade independently.
var fighter: Fighter
var samples: Array[Dictionary] = []
var clock := 0.0
var ribbon := ImmediateMesh.new()
const LIFETIME := 0.22

func setup(owner_fighter: Fighter) -> void:
	fighter = owner_fighter
	name = "WhiteWeaponTrail"
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	process_priority = 100
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
void fragment() {
 float edge = smoothstep(0.0, 0.12, UV.y) * (1.0-smoothstep(0.78,1.0,UV.y));
 float core = pow(max(0.0, 1.0-abs(UV.y-0.72)*3.0), 3.0);
 ALBEDO = mix(vec3(0.65,0.79,1.0), vec3(1.0), core);
 ALPHA = COLOR.a * edge * (0.48+core*0.52);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	material_override = mat
	custom_aabb = AABB(Vector3(-100,-20,-100),Vector3(200,100,200))

func _process(delta: float) -> void:
	clock += delta
	if not is_instance_valid(fighter): queue_free(); return
	var special := fighter.attack_kind.begins_with("art_") or not CombatRules.warning_type(fighter.attack_kind).is_empty() or fighter.attack_kind == "heavy"
	if not fighter.boss_strike_profile.is_empty(): special = true
	var striking := fighter.attack_left > 0 and special and fighter.attack_impact_left < 0.20 and fighter.attack_impact_left > -0.20 and not fighter.combat_locked
	if fighter.attack_left > 0 and fighter.attack_kind in ["art_one_mind","art_mortal_draw"]:
		var at := fighter.anim_player.current_animation_position
		striking = (at>=.22 and at<=.48) or (at>=1.59 and at<=2.22) if fighter.attack_kind=="art_one_mind" else (at>=.43 and at<=.78) or (at>=1.08 and at<=1.42)
	if fighter.attack_left > 0 and fighter.attack_kind in ["light","light_reverse","heavy","thrust"]:
		striking = fighter.attack_impact_left < .09 and fighter.attack_impact_left > -.11
	if fighter.reversal_left > 0 and fighter.anim_player.assigned_animation == "art_reversal": striking = true
	if fighter.attack_kind == "art_flow" and fighter.followup_left > 0 and fighter.followup_left < 0.20: striking = true
	var equipment := fighter.get_node_or_null("OathEquipment")
	if equipment != null and equipment.mode in ["sheathed","gun"]: striking = false
	if striking and fighter.presentation_weapon().is_visible_in_tree() and fighter.base_character.is_visible_in_tree():
		var segment := fighter.blade_segment()
		var tip := segment[1]
		var base := segment[0]
		if not samples.is_empty() and tip.distance_to(samples.back().tip) > 3.0: samples.clear()
		if samples.is_empty() or tip.distance_to(samples.back().tip) > 0.012:
			samples.append({"tip":tip, "base":base, "time":clock, "serial":fighter.attack_serial})
	while not samples.is_empty() and (clock-samples.front().time > LIFETIME or samples.size()>32): samples.pop_front()
	ribbon.clear_surfaces()
	if samples.size()<2: return
	var connected := false
	for index in range(1,samples.size()):
		if samples[index-1].serial == samples[index].serial:
			connected = true
			break
	if not connected: return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,samples.size()):
		var a := samples[i-1]
		var b := samples[i]
		if a.serial != b.serial: continue
		for corner in [[a,0.0],[a,1.0],[b,1.0],[a,0.0],[b,1.0],[b,0.0]]:
			var sample_: Dictionary = corner[0]
			var across: float = corner[1]
			var alpha := pow(clampf(1.0-(clock-sample_.time)/LIFETIME,0,1),1.4)
			ribbon.surface_set_color(Color(1,1,1,alpha))
			ribbon.surface_set_uv(Vector2((clock-sample_.time)/LIFETIME,across))
			ribbon.surface_add_vertex(sample_.base.lerp(sample_.tip, across * 1.12))
	ribbon.surface_end()
