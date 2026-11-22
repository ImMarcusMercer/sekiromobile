shader_type spatial;
render_mode cull_disabled;
uniform vec4 cloth_color : source_color = vec4(0.3, 0.2, 0.15, 1.0);
uniform vec2 bend = vec2(0.0);
uniform float phase = 0.0;
uniform float motion_amount = 1.0;
void vertex() {
	// UV.y runs from fixed shoulder seam to free hem. Bend away from
	// the body only, with a hard displacement bound and fixed top edge.
	float weight = smoothstep(0.12, 1.0, UV.y);
	VERTEX.z += weight * (abs(bend.x) + (sin(phase + UV.y * 3.0) + 1.0) * 0.009 * motion_amount);
	VERTEX.x += weight * bend.y * 0.45;
}
void fragment() {
	ALBEDO = cloth_color.rgb;
	ROUGHNESS = 0.96;
}
