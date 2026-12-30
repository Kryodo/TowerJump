shader_type canvas_item;

instance uniform float platform_height = 38.0;
uniform float reflection_height = 7.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// A richer violet-plum body gives the platform a softer, more toy-like read.
	vec3 top_color = vec3(0.16, 0.082, 0.29);
	vec3 mid_color = vec3(0.072, 0.037, 0.145);
	vec3 bottom_color = vec3(0.020, 0.011, 0.048);
	vec3 body = mix(top_color, mid_color, smoothstep(0.0, 0.50, vertical));
	body = mix(body, bottom_color, smoothstep(0.48, 1.0, vertical));

	// Broader bevel light and a diffuse reflection give the side more volume
	// without introducing a hard stripe or a metallic, industrial shine.
	float top_bevel = 1.0 - smoothstep(0.0, 0.24, vertical);
	body += vec3(0.46, 0.29, 0.70) * top_bevel * 0.23;

	float reflection_center = clamp(
		reflection_height / max(platform_height, 1.0) + 0.30,
		0.22,
		0.68
	);
	float broad_reflection = exp(-pow((vertical - reflection_center) / 0.27, 2.0));
	float reflection_shape = 0.82 + 0.18 * (
		1.0 - smoothstep(0.0, 0.52, abs(uv.x - 0.48))
	);
	body += vec3(0.30, 0.18, 0.44) * broad_reflection * reflection_shape * 0.18;

	// A restrained warm bounce adds a little playful color to the violet surface.
	float warm_reflection = exp(-pow(
		(vertical - (reflection_center + 0.17)) / 0.25,
		2.0
	));
	body += vec3(0.28, 0.085, 0.12) * warm_reflection * 0.10;

	float underside = smoothstep(0.68, 1.0, vertical);
	body *= 1.0 - underside * 0.28;

	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shading = 1.0 - smoothstep(0.0, 0.085, side_edge);
	body *= 1.0 - side_shading * 0.14;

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
	body += vec3(0.07, 0.11, 0.30) * wave;

	COLOR = vec4(body, 1.0);
}
