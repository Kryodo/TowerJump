shader_type canvas_item;

instance uniform float platform_height = 38.0;
uniform float reflection_height = 7.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;
instance uniform float dissolve_phase = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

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

	// The platform stays solid across its landing surface. Its underside
	// gradually loses opacity through an irregular, slowly drifting edge.
	float phase = TIME * 0.72 + dissolve_phase;
	float broad_flow = value_noise(vec2(
		uv.x * 2.7 + phase * 0.22,
		phase * 0.13 + uv.y * 0.55
	));
	float fine_flow = value_noise(vec2(
		uv.x * 8.0 - phase * 0.34,
		uv.y * 3.2 + phase * 0.22
	));
	// Let the dissolve climb into the lower half, not just the final few pixels.
	// Layered noise gives the boundary a soft, uneven, energy-eroded silhouette.
	float dissolve_edge = 0.54
		+ (broad_flow - 0.5) * 0.24
		+ (fine_flow - 0.5) * 0.12;
	float dissolve_end = min(dissolve_edge + 0.48, 0.99);
	float underside_fade = 1.0 - smoothstep(
		dissolve_edge,
		max(dissolve_end, dissolve_edge + 0.16),
		vertical
	);
	float wisps = value_noise(vec2(
		uv.x * 18.0 + phase * 0.38,
		uv.y * 6.0 - phase * 0.31
	));
	float dissolve_zone = smoothstep(
		dissolve_edge - 0.025,
		dissolve_edge + 0.12,
		vertical
	);
	float opacity = underside_fade
		* mix(1.0, mix(0.38, 1.0, wisps), dissolve_zone);
	float dissolve_halo = exp(-pow((vertical - dissolve_edge) / 0.21, 2.0));
	body += vec3(0.12, 0.045, 0.27) * dissolve_halo * 0.48;

	COLOR = vec4(body, clamp(opacity, 0.0, 1.0));
}
