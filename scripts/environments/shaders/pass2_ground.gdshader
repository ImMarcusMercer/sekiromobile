shader_type spatial;
uniform sampler2D ground_diff : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D ground_normal : hint_normal,filter_linear_mipmap;
uniform sampler2D rock_diff : source_color,filter_linear_mipmap;
uniform bool muddy=false;
varying vec3 world;
float noise(vec2 p){return .5+.25*sin(p.x*.41+sin(p.y*.38))+.17*sin(p.y*.83+p.x*.19)+.08*sin(p.x*2.6-p.y*1.9);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){vec2 uv=world.xz*.23;vec3 dirt=texture(ground_diff,uv).rgb;float macro=noise(world.xz*.30);float path=1.0-smoothstep(1.1,3.6,abs(world.x+sin(world.z*.10)*1.5));float clearing=1.0-smoothstep(4.0,11.0,length(world.xz));vec3 grass=dirt*vec3(.39,.48,.28);vec3 earth=dirt*vec3(.64,.55,.40);vec3 base=mix(grass,earth,max(path,clearing*.6));base*=mix(.75,1.15,macro);if(muddy){base=mix(base,vec3(.095,.087,.066),smoothstep(.62,.83,macro)*.65);}ALBEDO=base;NORMAL_MAP=texture(ground_normal,uv).rgb;NORMAL_MAP_DEPTH=.35;ROUGHNESS=muddy?mix(.95,.54,smoothstep(.62,.88,macro)):.94;AO=clamp(.76+macro*.24,0.0,1.0);}
