shader_type canvas_item;

instance uniform float platform_height = 38.0;
uniform float reflection_height = 7.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// Explicit Polygon2D UVs make the material gradient stable and readable.
	vec3 top_color = vec3(0.075, 0.045, 0.145);
	vec3 mid_color = vec3(0.030, 0.020, 0.070);
	vec3 bottom_color = vec3(0.008, 0.006, 0.023);
	vec3 body = mix(top_color, mid_color, smoothstep(0.0, 0.48, vertical));
	body = mix(body, bottom_color, smoothstep(0.42, 1.0, vertical));

	// Soft bevel along the top edge, followed by a darker lower side face.
	float top_bevel = 1.0 - smoothstep(0.0, 0.16, vertical);
	body += vec3(0.34, 0.22, 0.52) * top_bevel * 0.28;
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
	body += vec3(0.045, 0.10, 0.27) * wave;

	COLOR = vec4(body, 1.0);
}
