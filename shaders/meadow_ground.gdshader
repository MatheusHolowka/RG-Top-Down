shader_type spatial;

uniform vec4 dark_col : source_color = vec4(0.16, 0.16, 0.17, 1.0);
uniform vec4 light_col : source_color = vec4(0.30, 0.30, 0.31, 1.0);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wave_dir = vec2(0.75, 0.55);
	float wind = sin(TIME * 2.0 + dot(v_world.xz, wave_dir) * 0.28) * 0.5 + 0.5;
	float clump = sin(v_world.x * 0.85) * cos(v_world.z * 0.85) * 0.5 + 0.5;
	float t = clamp(wind * 0.65 + clump * 0.35, 0.0, 1.0);
	ALBEDO = mix(dark_col.rgb, light_col.rgb, t);
	ROUGHNESS = 0.94;
}
