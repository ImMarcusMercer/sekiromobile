shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 0.0;
uniform float life = 0.40;
uniform float mode = 0.0; // 0: steel, 1: crimson ink, 2: pressure front
uniform float phase = 0.0;
varying vec3 pos;
float noise(vec2 p) {
	return (sin(p.x*13.0+sin(p.y*7.0))*sin(p.y*17.0+p.x*4.0)+1.0)*0.5;
}
void vertex() { pos=VERTEX; }
void fragment() {
	float t=clamp(age/life,0.0,1.0);
	float n=noise(vec2(UV.x*7.0+phase-age*4.0,UV.y*3.0+age*2.0));
	float ragged=noise(vec2(UV.x*26.0+phase,UV.y*8.0-age*6.0));
	float taper=pow(max(0.0,sin(UV.x*3.14159265)),0.55);
	float width=(0.15+0.74*taper)*(1.0-t*0.50);
	float edge=1.0-smoothstep(width-0.18,width,UV.y+(n-0.5)*0.48+(ragged-0.5)*0.18);
	float dissolve=smoothstep(t*0.80,t*0.80+0.24,ragged*0.6+n*0.4+0.10);
	float core=pow(max(0.0,1.0-UV.y),4.0);
	vec3 steel=mix(vec3(0.34,0.48,0.58),vec3(0.90,0.97,1.0),core);
	vec3 crimson=mix(vec3(0.035,0.007,0.018),vec3(0.78,0.025,0.04),pow(1.0-UV.y,11.0));
	vec3 wind=mix(vec3(0.62,0.72,0.77),vec3(0.94,0.98,1.0),n*core);
	ALBEDO=mode>1.5?wind:(mode>0.5?crimson:steel);
	ALPHA=edge*dissolve*pow(1.0-t,1.3)*(mode>1.5?0.52:0.85)*(0.55+core*0.45);
}
