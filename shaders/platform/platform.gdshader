shader_type canvas_item;

instance uniform float platform_height = 30.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// Readable violet upper surface, richer midtone, and a compact dark
	// underside. The transition is shallow so the object never becomes a blob.
	vec3 top_color = vec3(0.205, 0.115, 0.335);
	vec3 mid_color = vec3(0.115, 0.058, 0.205);
	vec3 lower_color = vec3(0.040, 0.022, 0.085);
	vec3 body = mix(top_color, mid_color, smoothstep(0.04, 0.72, vertical));
	body = mix(body, lower_color, smoothstep(0.70, 1.0, vertical));

	// A broad soft highlight gives the landing surface the glossy, tactile
	// quality from the mechanical prototype without adding a separate plate.
	float top_gloss = exp(-pow((vertical - 0.12) / 0.15, 2.0));
	float gloss_breakup = 0.80 + 0.20 * sin(uv.x * 5.5 + 0.7);
	body += vec3(0.22, 0.13, 0.34) * top_gloss * gloss_breakup * 0.26;

	// Two low-contrast diagonal facets on the shallow underside create a
	// prismatic shard read. They are material planes, not attached components.
	float left_facet_line = 0.73 - uv.x * 0.28;
	float right_facet_line = 0.70 + (1.0 - uv.x) * 0.24;
	float left_facet = smoothstep(left_facet_line - 0.035, left_facet_line + 0.035, vertical);
	float right_facet = smoothstep(right_facet_line - 0.035, right_facet_line + 0.035, vertical);
	body += vec3(0.055, 0.028, 0.095) * left_facet * 0.50;
	body *= 1.0 - right_facet * 0.13;

	// Fine internal tonal variation keeps the material from looking plastic,
	// but remains intentionally subtle at normal mobile viewing size.
	float drift = sin(uv.x * 7.0 + sin(uv.y * 4.0) * 1.2);
	float grain = sin(uv.x * 16.0 - uv.y * 8.0 + drift) *
		sin(uv.y * 11.0 + uv.x * 3.5);
	body *= 0.985 + grain * 0.018;

	// A soft upper rim reflection supports the neon without outlining the
	// whole shard. The actual landing edge is rendered by the separate shader.
	float upper_reflection = 1.0 - smoothstep(0.02, 0.12, vertical);
	body += vec3(0.12, 0.075, 0.22) * upper_reflection * 0.16;

	float landing_wave_outer = 1.0 - smoothstep(
		0.035,
		0.24,
		abs(vertical - landing_pulse)
	);
	float landing_wave_core = 1.0 - smoothstep(
		0.01,
		0.07,
		abs(vertical - landing_pulse)
	);
	float landing_wave = (landing_wave_outer * 0.30 + landing_wave_core * 0.70) *
		smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.12, 0.15, 0.38) * landing_wave;

	COLOR = vec4(body, 1.0);
}
