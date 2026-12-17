shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform sampler2D env_texture : filter_nearest;
uniform sampler2D glyph_atlas : filter_nearest;
uniform sampler2D char_glyph_atlas : filter_nearest;
uniform bool has_env_texture = false;

uniform vec2 world_cell_size = vec2(6.0, 8.0);
uniform vec2 char_cell_size = vec2(4.0, 5.0);
uniform float brightness : hint_range(0.5, 3.5, 0.05) = 1.35;
uniform float char_brightness : hint_range(0.5, 3.5, 0.05) = 1.40;
uniform bool enabled = true;

float luminance(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Pure B&W for world & clothes; vivid full color for saturated oriental accents (blue saddle, flaming hooves, Torii, sparks)
vec3 apply_monochrome_with_accents(vec3 col, out float is_colored_accent) {
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));
	float sat = (max_c > 0.001) ? ((max_c - min_c) / max_c) : 0.0;
	is_colored_accent = smoothstep(0.34, 0.58, sat);
	return mix(vec3(luminance(col)), col, is_colored_accent);
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	if (!enabled) {
		COLOR = texture(screen_texture, SCREEN_UV);
	} else {
		vec2 tex_size = vec2(textureSize(screen_texture, 0));
		vec2 pixel_pos = SCREEN_UV * tex_size;

		vec3 screen_px = texture(screen_texture, SCREEN_UV).rgb;
		vec3 env_px = has_env_texture ? texture(env_texture, SCREEN_UV).rgb : screen_px;
		float diff_here = has_env_texture ? length(screen_px - env_px) : 0.0;

		vec2 char_coord = floor(pixel_pos / char_cell_size);
		vec2 char_origin = char_coord * char_cell_size;
		vec2 char_center_uv = clamp((char_origin + char_cell_size * 0.5) / tex_size, vec2(0.0), vec2(1.0));
		vec3 center_char_px = texture(screen_texture, char_center_uv).rgb;
		float diff_center = has_env_texture ? length(center_char_px - texture(env_texture, char_center_uv).rgb) : 0.0;

		vec2 uv0 = clamp((char_origin + char_cell_size * vec2(0.25, 0.25)) / tex_size, vec2(0.0), vec2(1.0));
		vec2 uv1 = clamp((char_origin + char_cell_size * vec2(0.75, 0.25)) / tex_size, vec2(0.0), vec2(1.0));
		vec2 uv2 = clamp((char_origin + char_cell_size * vec2(0.25, 0.75)) / tex_size, vec2(0.0), vec2(1.0));
		vec2 uv3 = clamp((char_origin + char_cell_size * vec2(0.75, 0.75)) / tex_size, vec2(0.0), vec2(1.0));

		vec3 s0 = texture(screen_texture, uv0).rgb;
		vec3 s1 = texture(screen_texture, uv1).rgb;
		vec3 s2 = texture(screen_texture, uv2).rgb;
		vec3 s3 = texture(screen_texture, uv3).rgb;

		float d0 = has_env_texture ? length(s0 - texture(env_texture, uv0).rgb) : 0.0;
		float d1 = has_env_texture ? length(s1 - texture(env_texture, uv1).rgb) : 0.0;
		float d2 = has_env_texture ? length(s2 - texture(env_texture, uv2).rgb) : 0.0;
		float d3 = has_env_texture ? length(s3 - texture(env_texture, uv3).rgb) : 0.0;

		bool is_char = has_env_texture && (diff_here > 0.012 || diff_center > 0.012 || d0 > 0.012 || d1 > 0.012 || d2 > 0.012 || d3 > 0.012);

		if (is_char) {
			vec3 chosen_col = center_char_px;
			if (diff_center <= 0.012) {
				float best_lum = -1.0;
				chosen_col = vec3(0.0);
				if (diff_here > 0.012) {
					best_lum = luminance(screen_px);
					chosen_col = screen_px;
				}
				if (d0 > 0.012 && luminance(s0) > best_lum) {
					best_lum = luminance(s0);
					chosen_col = s0;
				}
				if (d1 > 0.012 && luminance(s1) > best_lum) {
					best_lum = luminance(s1);
					chosen_col = s1;
				}
				if (d2 > 0.012 && luminance(s2) > best_lum) {
					best_lum = luminance(s2);
					chosen_col = s2;
				}
				if (d3 > 0.012 && luminance(s3) > best_lum) {
					best_lum = luminance(s3);
					chosen_col = s3;
				}
			}

			float is_accent = 0.0;
			vec3 mono_col = apply_monochrome_with_accents(chosen_col, is_accent);
			float lum = luminance(chosen_col);
			float mapped = clamp(pow(clamp(lum, 0.0, 1.0), 0.78), 0.0, 1.0);
			int glyph_id = int(clamp(floor(mapped * 16.0), 1.0, 15.0));

			if (is_accent > 0.5) {
				float sh = hash21(char_coord);
				if (sh < 0.45) {
					glyph_id = 8; // '*' on 5x7 or '=' on 4x5
				} else if (sh < 0.70) {
					glyph_id = 7; // '+'
				} else if (sh < 0.85) {
					glyph_id = 12; // 'Z'
				} else {
					glyph_id = 15; // '#'
				}
			}

			vec2 local_uv = fract(pixel_pos / char_cell_size);
			vec2 atlas_uv = vec2((float(glyph_id) + local_uv.x) / 16.0, local_uv.y);
			float mask = textureLod(char_glyph_atlas, atlas_uv, 0.0).r;

			float boost = mix(char_brightness, 2.1, is_accent);
			vec3 fg_color = clamp(mono_col * boost, vec3(0.0), vec3(1.0));
			COLOR = vec4(fg_color * mask, 1.0);
		} else {
			vec2 cell_coord = floor(pixel_pos / world_cell_size);
			vec2 cell_origin = cell_coord * world_cell_size;

			// 2x2 anti-aliased cell sampling for clean tonal shading across all zoom tiers
			vec2 w_uv0 = clamp((cell_origin + world_cell_size * vec2(0.25, 0.25)) / tex_size, vec2(0.0), vec2(1.0));
			vec2 w_uv1 = clamp((cell_origin + world_cell_size * vec2(0.75, 0.25)) / tex_size, vec2(0.0), vec2(1.0));
			vec2 w_uv2 = clamp((cell_origin + world_cell_size * vec2(0.25, 0.75)) / tex_size, vec2(0.0), vec2(1.0));
			vec2 w_uv3 = clamp((cell_origin + world_cell_size * vec2(0.75, 0.75)) / tex_size, vec2(0.0), vec2(1.0));

			vec3 center_col = (
				texture(screen_texture, w_uv0).rgb +
				texture(screen_texture, w_uv1).rgb +
				texture(screen_texture, w_uv2).rgb +
				texture(screen_texture, w_uv3).rgb
			) * 0.25;
			float lum_c = luminance(center_col);

			int glyph_id = 0;
			if (lum_c > 0.014) {
				float mapped = clamp(pow(clamp(lum_c, 0.0, 1.0), 0.78), 0.0, 1.0);
				glyph_id = int(clamp(floor(mapped * 16.0), 1.0, 15.0));

				// Subtle organic < > alternation strictly in the meadow band
				if (glyph_id == 5 || glyph_id == 6) {
					float h = hash21(cell_coord);
					if (h < 0.45) {
						glyph_id = 5; // '<'
					} else if (h < 0.90) {
						glyph_id = 6; // '>'
					} else {
						glyph_id = 7; // '+'
					}
				}
			}

			vec2 local_uv = fract(pixel_pos / world_cell_size);
			vec2 atlas_uv = vec2((float(glyph_id) + local_uv.x) / 16.0, local_uv.y);
			float mask = textureLod(glyph_atlas, atlas_uv, 0.0).r;

			float is_accent = 0.0;
			vec3 mono_col = apply_monochrome_with_accents(center_col, is_accent);
			vec3 fg_color = clamp(mono_col * brightness, vec3(0.0), vec3(1.0));
			COLOR = vec4(fg_color * mask, 1.0);
		}
	}
}
