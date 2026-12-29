shader_type canvas_item;

instance uniform float platform_height = 38.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);
	vec3 top_color = vec3(0.075, 0.048, 0.145);
	vec3 mid_color = vec3(0.036, 0.024, 0.083);
	vec3 lower_color = vec3(0.010, 0.008, 0.027);
	vec3 body = mix(top_color, mid_color, smoothstep(0.0, 0.50, vertical));
	body = mix(body, lower_color, smoothstep(0.48, 1.0, vertical));

	// Subtle internal variation: an unknown energy-infused material, not metal,
	// stone texture or separate painted panels.
	float drift = sin(uv.x * 8.0 + sin(uv.y * 5.0) * 1.3);
	float soft_mottle = sin(uv.x * 17.0 - uv.y * 9.0 + drift) *
		sin(uv.y * 13.0 + uv.x * 4.0);
	body *= 0.985 + soft_mottle * 0.018;

	float top_reflection = 1.0 - smoothstep(0.0, 0.13, vertical);
	body += vec3(0.22, 0.14, 0.36) * top_reflection * 0.13;
	body *= 1.0 - smoothstep(0.76, 1.0, vertical) * 0.20;

	float edge_distance = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float edge_shade = 1.0 - smoothstep(0.0, 0.055, edge_distance);
	body *= 1.0 - edge_shade * 0.12;

	float wave_outer = 1.0 - smoothstep(0.035, 0.22, abs(vertical - landing_pulse));
	float wave_core = 1.0 - smoothstep(0.01, 0.065, abs(vertical - landing_pulse));
	float landing_wave = (wave_outer * 0.28 + wave_core * 0.72) * smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.07, 0.10, 0.30) * landing_wave;
	COLOR = vec4(body, 1.0);
}
