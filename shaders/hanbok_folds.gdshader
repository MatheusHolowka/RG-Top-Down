shader_type spatial;

uniform vec4 dark_col : source_color = vec4(0.08, 0.08, 0.09, 1.0);
uniform vec4 mid_col : source_color = vec4(0.32, 0.32, 0.35, 1.0);
uniform vec4 rim_col : source_color = vec4(0.95, 0.95, 0.98, 1.0);
uniform float fold_freq = 26.0;
uniform float rim_power = 1.7;

varying vec3 v_local;

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float fold = sin(v_local.y * fold_freq + v_local.x * 8.0) * 0.5 + 0.5;
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 fabric = mix(dark_col.rgb, mid_col.rgb, smoothstep(0.2, 0.85, fold));
	vec3 col = mix(fabric, rim_col.rgb, clamp(fresnel * 0.92, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.72;
}
