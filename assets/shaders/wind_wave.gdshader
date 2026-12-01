shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.8,0.93,1.0,0.6);
uniform float phase = 0.0;
void fragment() {
	float edge = smoothstep(0.0,0.15,UV.y)*(1.0-smoothstep(0.68,1.0,UV.y));
	float tip = pow(max(sin(UV.x*3.14159),0.0),0.65);
	float fibers = 0.55+0.45*sin(UV.x*83.0+UV.y*13.0-TIME*17.0+phase);
	ALBEDO = tint.rgb;
	ALPHA = tint.a*edge*tip*mix(0.45,1.0,fibers);
}
