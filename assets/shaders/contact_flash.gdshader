shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 0.0;
uniform float strength = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.0),vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.0),vec4(INV_VIEW_MATRIX[2].xyz*length(MODEL_MATRIX[2].xyz),0.0),MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p=UV*2.0-1.0;
	float r=length(p);
	float angle=atan(p.y,p.x);
	float core=pow(max(0.0,1.0-r*3.0),3.0);
	float ray=pow(abs(cos(angle*3.0)),24.0)*pow(max(0.0,1.0-r),4.0);
	float ring=exp(-abs(r-(0.16+age*4.0))*65.0)*0.24;
	float envelope=pow(clamp(1.0-age/0.14,0.0,1.0),2.0);
	ALBEDO=mix(vec3(1.0,0.45,0.07),vec3(1.0,0.96,0.80),core)*strength;
	ALPHA=(core+ray+ring)*envelope;
}
