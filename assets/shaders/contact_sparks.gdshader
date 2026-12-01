shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 0.0;
uniform float life = 0.48;
uniform float strength = 1.0;
varying float fade;
void vertex() {
	float t = max(0.0,age-COLOR.a*0.012);
	vec3 velocity = VERTEX;
	vec3 axis = normalize(velocity+vec3(0.0,-7.0*t,0.0));
	vec3 side = normalize(cross(axis,vec3(0.0,0.0,1.0))+vec3(0.001,0.0,0.0));
	fade = pow(clamp(1.0-t/life,0.0,1.0),1.5);
	VERTEX = velocity*t+vec3(0.0,-3.5*t*t,0.0)+axis*(UV.x-0.5)*(0.08+COLOR.r*0.30)*fade+side*(UV.y-0.5)*0.021;
}
void fragment() {
	float filament = pow(max(0.0,1.0-abs(UV.y-0.5)*2.0),1.5);
	ALBEDO = mix(vec3(1.0,0.25,0.035),vec3(1.0,0.88,0.48),fade)*strength;
	ALPHA = filament*fade;
}
