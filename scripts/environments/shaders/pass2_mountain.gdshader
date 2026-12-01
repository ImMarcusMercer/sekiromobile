shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D stone : source_color,filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color=vec3(.27,.34,.32);
uniform vec3 haze : source_color=vec3(.53,.64,.69);
varying vec3 world;
varying vec3 terrain_normal;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;terrain_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){vec3 tex=texture(stone,world.xz*.04+world.yy*.035).rgb;float value=dot(tex,vec3(.30,.59,.11));float shade=.65+.35*max(0.0,dot(normalize(terrain_normal),normalize(vec3(.35,.75,.50))));float distance_=length(world.xz-CAMERA_POSITION_WORLD.xz);ALBEDO=mix(value*tint*shade*1.6,haze,smoothstep(65.0,290.0,distance_)*.82);ROUGHNESS=1.0;}
