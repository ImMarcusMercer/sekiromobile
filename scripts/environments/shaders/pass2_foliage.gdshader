shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf_map : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal,filter_linear_mipmap;
uniform float wind_strength=.08;
uniform vec3 tint : source_color=vec3(1.0);
void vertex(){vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;float phase=TIME*1.15+world.x*.18+world.z*.12;float tip=clamp(VERTEX.y,0.0,1.5);VERTEX.x+=sin(phase)*wind_strength*tip;VERTEX.z+=cos(phase*.73)*wind_strength*tip*.35;NORMAL=normalize(vec3(.15,.85,.25));}
void fragment(){vec4 tex=texture(leaf_map,UV);ALBEDO=tex.rgb*tint*COLOR.rgb;ALPHA=tex.a;ALPHA_SCISSOR_THRESHOLD=.43;ROUGHNESS=texture(rough_map,UV).r;NORMAL_MAP=texture(normal_map,UV).rgb;NORMAL_MAP_DEPTH=.25;SPECULAR=.12;}
