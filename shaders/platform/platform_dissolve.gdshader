shader_type canvas_item;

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
	float phase = TIME * 0.13 + dissolve_phase;

	// Broad flow gives the lower edge a slow, organic drift. Finer noise
	// breaks it into soft wisps instead of a uniform transparent gradient.
	float broad_flow = value_noise(vec2(
		uv.x * 3.1 + phase * 0.08,
		phase * 0.16 + uv.y * 0.7
	));
	float fine_flow = value_noise(vec2(
		uv.x * 11.0 - phase * 0.12,
		uv.y * 4.0 + phase * 0.11
	));
	float dissolve_edge = 0.68
		+ (broad_flow - 0.5) * 0.15
		+ (fine_flow - 0.5) * 0.075;
	float dissolve_end = min(dissolve_edge + 0.34, 0.975);
	float fade = 1.0 - smoothstep(
		dissolve_edge,
		max(dissolve_end, dissolve_edge + 0.12),
		uv.y
	);
	float wisps = value_noise(vec2(
		uv.x * 22.0 + phase * 0.11,
		uv.y * 8.0 - phase * 0.15
	));
	float dissolve_zone = smoothstep(dissolve_edge - 0.05, dissolve_edge + 0.14, uv.y);
	float opacity = fade * mix(1.0, mix(0.70, 1.0, wisps), dissolve_zone);

	// A faint violet haze lives around the dissolving boundary, not as a
	// hard outline but as the last trace of the platform fading into space.
	float edge_haze = exp(-pow((uv.y - dissolve_edge) / 0.17, 2.0));
	vec4 layer = COLOR;
	layer.rgb += vec3(0.055, 0.020, 0.105) * edge_haze * 0.55;
	layer.a *= clamp(opacity, 0.0, 1.0);
	COLOR = layer;
}
