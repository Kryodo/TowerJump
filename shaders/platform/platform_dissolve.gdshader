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
	float phase = TIME * 0.72 + dissolve_phase;

	// Broad flow moves the boundary over time; finer flow breaks it into
	// soft, translucent tendrils rather than a straight transparent cutoff.
	float broad_flow = value_noise(vec2(
		uv.x * 2.6 + phase * 0.22,
		phase * 0.13 + uv.y * 0.58
	));
	float fine_flow = value_noise(vec2(
		uv.x * 8.5 - phase * 0.34,
		uv.y * 3.3 + phase * 0.22
	));
	float dissolve_edge = 0.52
		+ (broad_flow - 0.5) * 0.24
		+ (fine_flow - 0.5) * 0.12;
	float dissolve_end = min(dissolve_edge + 0.50, 0.99);
	float fade = 1.0 - smoothstep(
		dissolve_edge,
		max(dissolve_end, dissolve_edge + 0.16),
		uv.y
	);
	float wisps = value_noise(vec2(
		uv.x * 19.0 + phase * 0.38,
		uv.y * 6.5 - phase * 0.31
	));
	float dissolve_zone = smoothstep(
		dissolve_edge - 0.025,
		dissolve_edge + 0.12,
		uv.y
	);
	float opacity = fade
		* mix(1.0, mix(0.28, 1.0, wisps), dissolve_zone);

	// A faint violet haze lives around the dissolving boundary, not as a
	// hard outline but as the last trace of the platform fading into space.
	float edge_haze = exp(-pow((uv.y - dissolve_edge) / 0.22, 2.0));
	vec4 layer = COLOR;
	layer.rgb += vec3(0.095, 0.035, 0.22) * edge_haze * 0.72;
	layer.a *= clamp(opacity, 0.0, 1.0);
	COLOR = layer;
}
