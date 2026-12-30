shader_type canvas_item;

instance uniform float platform_height = 38.0;
uniform float reflection_height = 7.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// Explicit Polygon2D UVs make the material gradient stable and readable.
	vec3 top_color = vec3(0.18, 0.105, 0.31);
	vec3 mid_color = vec3(0.082, 0.048, 0.17);
	vec3 bottom_color = vec3(0.026, 0.018, 0.064);
	vec3 body = mix(top_color, mid_color, smoothstep(0.0, 0.48, vertical));
	body = mix(body, bottom_color, smoothstep(0.42, 1.0, vertical));

	// Soft bevel along the top edge, followed by a darker lower side face.
	float top_bevel = 1.0 - smoothstep(0.0, 0.16, vertical);
	body += vec3(0.66, 0.40, 0.78) * top_bevel * 0.25;
	float underside = smoothstep(0.72, 1.0, vertical);
	body *= 1.0 - underside * 0.22;

	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shading = 1.0 - smoothstep(0.0, 0.075, side_edge);
	body *= 1.0 - side_shading * 0.20;

	// The landing bloom travels across the actual body material, not the neon line.
	float wave_outer = 1.0 - smoothstep(
		0.035,
		0.20,
		abs(vertical - landing_pulse)
	);
	float wave_core = 1.0 - smoothstep(
		0.01,
		0.065,
		abs(vertical - landing_pulse)
	);
	float wave = wave_outer * 0.35 + wave_core * 0.65;
	wave *= smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.10, 0.20, 0.42) * wave;

	COLOR = vec4(body, 1.0);
}
