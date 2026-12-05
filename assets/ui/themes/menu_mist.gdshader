shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform float motion = 1.0;
uniform float strength = 1.0;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
 vec2 uv=UV; float t=TIME*motion*.025;
 float halo=exp(-length((uv-vec2(.5,.46))*vec2(1.6,1.0))*3.2);
 float mist=noise(uv*vec2(5.0,7.0)+vec2(t,0))*.65+noise(uv*vec2(11.0,13.0)-vec2(t*.6,t))*.35;
 float band=exp(-pow((uv.y-.72)*4.0,2.0));
 float edge=smoothstep(0.0,.15,uv.x)*smoothstep(0.0,.15,1.0-uv.x)*smoothstep(0.0,.12,uv.y)*smoothstep(0.0,.12,1.0-uv.y);
 ALBEDO=vec3(.09,.14,.18)+vec3(.12,.15,.17)*halo;
 ALPHA=edge*(halo*.65+mist*band*.30)*strength;
}
