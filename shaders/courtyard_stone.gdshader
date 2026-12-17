shader_type spatial;

uniform vec4 base_col : source_color = vec4(0.18, 0.18, 0.19, 1.0);
uniform float var_strength = 0.05;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wave = sin(v_world.x * 1.1) * cos(v_world.z * 1.1) * 0.6 + sin((v_world.x + v_world.z) * 2.3) * 0.4;
	ALBEDO = clamp(base_col.rgb + vec3(wave * var_strength), vec3(0.02), vec3(1.0));
	ROUGHNESS = 0.88;
}
