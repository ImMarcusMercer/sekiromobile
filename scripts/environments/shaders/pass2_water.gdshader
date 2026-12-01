shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripple : hint_normal,filter_linear_mipmap;
uniform bool cascade=false;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){vec2 p=cascade?vec2(world.x*.2,world.y*.08+TIME*.17):world.xz*.08+vec2(TIME*.045,0.0);vec3 normal_a=texture(ripple,p).rgb;vec3 normal_b=texture(ripple,p*1.7-vec2(TIME*.035)).rgb;NORMAL_MAP=mix(normal_a,normal_b,.45);NORMAL_MAP_DEPTH=.65;float flow=.5+.5*sin(world.x*2.8+world.y*.4+TIME*3.0);float river_center=-sin((world.x+175.0)/7.5*.16)*4.0;float bank=smoothstep(3.3,4.3,abs(world.z-river_center));float foam=cascade?smoothstep(.48,.9,flow):bank*flow*.55;ALBEDO=mix(vec3(.045,.17,.19),vec3(.65,.73,.69),foam);ROUGHNESS=cascade?.62:.30;SPECULAR=.45;}
