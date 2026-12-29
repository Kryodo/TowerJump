shader_type canvas_item;

instance uniform float platform_height = 34.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// Readable violet upper surface, richer midtone, and a compact dark
	// underside. The transitions are intentionally visible at mobile scale.
	vec3 top_color = vec3(0.30, 0.17, 0.48);
	vec3 mid_color = vec3(0.17, 0.085, 0.30);
	vec3 lower_color = vec3(0.060, 0.030, 0.125);
	vec3 body = mix(top_color, mid_color, smoothstep(0.03, 0.68, y));
	body = mix(body, lower_color, smoothstep(0.68, 1.0, y));

	// Broad glossy reflection across the landing surface, with a soft
	// off-centre hotspot and a stretched upper highlight.
	float gloss_x = exp(-pow((x - 0.34) / 0.46, 2.0));
	float gloss_y = exp(-pow((y - 0.25) / 0.18, 2.0));
	float broad_gloss = gloss_x * gloss_y;
	float top_sheen = exp(-pow((y - (0.12 + x * 0.045)) / 0.055, 2.0));
	body += vec3(0.28, 0.19, 0.43) * broad_gloss * 0.52;
	body += vec3(0.20, 0.14, 0.34) * top_sheen * 0.34;

	// Two low-contrast diagonal planes on the shallow underside create a
	// prismatic finish without looking like attached mechanical parts.
	float left_plane_line = 0.71 - x * 0.25;
	float right_plane_line = 0.70 + (1.0 - x) * 0.22;
	float left_plane = smoothstep(left_plane_line - 0.035, left_plane_line + 0.035, y);
	float right_plane = smoothstep(right_plane_line - 0.035, right_plane_line + 0.035, y);
	body += vec3(0.075, 0.040, 0.13) * left_plane * 0.58;
	body *= 1.0 - right_plane * 0.16;

	float edge_distance = min(min(x, 1.0 - x), min(y, 1.0 - y));
	float edge_shade = 1.0 - smoothstep(0.0, 0.045, edge_distance);
	body *= 1.0 - edge_shade * 0.12;

	float landing_outer = 1.0 - smoothstep(0.04, 0.24, abs(y - landing_pulse));
	float landing_core = 1.0 - smoothstep(0.012, 0.075, abs(y - landing_pulse));
	float landing_wave = (landing_outer * 0.30 + landing_core * 0.70) *
		smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.12, 0.15, 0.36) * landing_wave;

	COLOR = vec4(body, 1.0);
}
