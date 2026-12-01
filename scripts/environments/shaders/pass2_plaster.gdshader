shader_type spatial;
uniform sampler2D wood : source_color,filter_linear_mipmap;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){float grain=texture(wood,world.xz*.27+world.yy*.18).r;float stains=.5+.5*sin(world.x*1.7+world.z*2.1+sin(world.y*3.0));vec3 plaster=mix(vec3(.51,.49,.41),vec3(.76,.74,.65),grain*.45+stains*.25);float damp=(1.0-smoothstep(.3,1.5,world.y))*(.6+.4*stains);ALBEDO=mix(plaster,vec3(.28,.32,.23),damp*.43)*COLOR.rgb;ROUGHNESS=.94;AO=.85+.15*grain;}
