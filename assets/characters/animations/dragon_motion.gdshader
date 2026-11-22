shader_type spatial;
uniform vec4 skin_color : source_color = vec4(0.282,0.49,0.471,1.0);
uniform float phase = 0.0;
uniform float amplitude = 0.03;
void vertex() {
	float weight = UV.y * UV.y;
	VERTEX.x += sin(phase + UV.y * 3.0) * weight * amplitude;
}
void fragment() {
	ALBEDO = skin_color.rgb;
	METALLIC = 0.25;
	ROUGHNESS = 0.7;
}
