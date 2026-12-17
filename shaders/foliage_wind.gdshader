shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo_color : source_color = vec4(0.10, 0.12, 0.11, 1.0);
uniform vec4 tip_color : source_color = vec4(0.32, 0.36, 0.33, 1.0);
uniform float wind_speed = 2.0;
uniform float wind_strength = 0.28;
uniform float gust_scale = 0.22;
uniform bool is_grass = true;

varying float v_tip_factor;
varying float v_gust_sheen;

void vertex() {
	vec3 world_origin = MODEL_MATRIX[3].xyz;
	vec2 wave_dir = vec2(0.75, 0.55);
	float phase = dot(world_origin.xz, wave_dir) * gust_scale;

	float rolling_gust = sin(TIME * wind_speed + phase);
	float flutter = cos(TIME * (wind_speed * 2.4) + phase * 1.9 + VERTEX.x * 2.5);
	float gust = (rolling_gust * 0.72 + flutter * 0.28) * wind_strength;

	v_gust_sheen = clamp(rolling_gust * 0.5 + 0.5, 0.0, 1.0);

	if (is_grass) {
		float h = clamp(VERTEX.y, 0.0, 1.5);
		v_tip_factor = clamp(h / 0.65, 0.0, 1.0);
		VERTEX.x += gust * wave_dir.x * h * h;
		VERTEX.z += gust * wave_dir.y * h * h;
	} else {
		float sway_weight = clamp((VERTEX.y + 0.6) * 0.5, 0.0, 1.2);
		v_tip_factor = clamp((VERTEX.y + 0.4) * 0.6, 0.0, 1.0);
		VERTEX.x += sin(TIME * wind_speed + world_origin.x * 0.45 + VERTEX.y * 0.9) * wind_strength * sway_weight;
		VERTEX.z += cos(TIME * (wind_speed * 0.85) + world_origin.z * 0.45 + VERTEX.y * 0.7) * wind_strength * 0.65 * sway_weight;
	}
}

void fragment() {
	vec3 base_col = mix(albedo_color.rgb, tip_color.rgb, v_tip_factor);
	vec3 sheen_boost = base_col * (1.0 + v_gust_sheen * v_tip_factor * 0.35);
	ALBEDO = sheen_boost;
	ROUGHNESS = 0.88;
}
