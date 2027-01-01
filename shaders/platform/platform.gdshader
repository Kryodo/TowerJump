shader_type canvas_item;

instance uniform float platform_height = 26.0;
uniform float reflection_height = 5.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// Three broad enamel planes give the slim shell a clear toon-lit volume.
	vec3 crown_color = vec3(0.37, 0.21, 0.61);
	vec3 body_color = vec3(0.19, 0.085, 0.34);
	vec3 underside_color = vec3(0.055, 0.021, 0.13);
	vec3 body = mix(crown_color, body_color, smoothstep(0.18, 0.58, vertical));
	body = mix(body, underside_color, smoothstep(0.56, 1.0, vertical));

	// A broad upper bevel reads as painted light rather than a glass reflection.
	float upper_bevel = 1.0 - smoothstep(0.025, 0.30, vertical);
	body += vec3(0.74, 0.49, 1.02) * upper_bevel * 0.24;

	float reflection_center = clamp(
		reflection_height / max(platform_height, 1.0) + 0.24,
		0.16,
		0.64
	);
	float broad_reflection = exp(-pow((vertical - reflection_center) / 0.34, 2.0));
	float reflection_shape = 0.82 + 0.18 * (
		1.0 - smoothstep(0.0, 0.68, abs(uv.x - 0.38))
	);
	body += vec3(0.48, 0.29, 0.72) * broad_reflection * reflection_shape * 0.19;

	// Restrained warm bounce gives the underside a little personality.
	float warm_reflection = exp(-pow((uv.x - 0.78) / 0.44, 2.0)
		- pow((vertical - 0.76) / 0.30, 2.0));
	body += vec3(0.72, 0.23, 0.31) * warm_reflection * 0.13;

	float underside = smoothstep(0.76, 1.0, vertical);
	body *= 1.0 - underside * 0.18;

	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shading = 1.0 - smoothstep(0.0, 0.10, side_edge);
	body *= 1.0 - side_shading * 0.12;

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