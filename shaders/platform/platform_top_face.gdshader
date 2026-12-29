shader_type canvas_item;

instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;
instance uniform float approach_charge = 0.0;
instance uniform float activated = 0.0;
instance uniform float landing_confirm = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// Soft violet enamel: a brighter centre and gently shaded far edge.
	vec3 top_base = vec3(0.43, 0.275, 0.62);
	vec3 top_shadow = vec3(0.25, 0.145, 0.42);
	vec3 surface = mix(top_base, top_shadow, smoothstep(0.20, 1.0, y));

	// Broad, deliberately visible cartoon gloss. The highlight is an area of
	// reflected light, not another hard stripe or decorative inset.
	float gloss_blob = exp(-pow((x - 0.34) / 0.42, 2.0)) *
		exp(-pow((y - 0.30) / 0.27, 2.0));
	float gloss_sweep = exp(-pow((y - (0.13 + x * 0.075)) / 0.065, 2.0)) *
		smoothstep(0.02, 0.16, x) * (1.0 - smoothstep(0.72, 0.95, x));
	float secondary_gloss = exp(-pow((x - 0.78) / 0.18, 2.0)) *
		exp(-pow((y - 0.42) / 0.20, 2.0));
	surface += vec3(0.30, 0.22, 0.43) * gloss_blob * 0.72;
	surface += vec3(0.38, 0.29, 0.52) * gloss_sweep * 0.62;
	surface += vec3(0.16, 0.105, 0.25) * secondary_gloss * 0.28;

	// Neon spill is reflected into the upper enamel. Its hue follows the
	// exact approach/activation state of the separate neon core.
	float charge = clamp(approach_charge, 0.0, 1.0);
	float active = clamp(activated, 0.0, 1.0);
	float confirm = clamp(landing_confirm, 0.0, 1.0);
	float edge_reflection = exp(-pow((y - 0.10) / 0.15, 2.0));
	vec3 violet_light = vec3(0.42, 0.15, 1.15);
	vec3 cyan_light = vec3(0.08, 0.88, 1.55);
	vec3 edge_light = mix(
		violet_light,
		cyan_light,
		clamp(charge * 0.78 + active * 0.92, 0.0, 1.0)
	);
	edge_light = mix(edge_light, vec3(1.0, 1.15, 1.55), confirm);
	surface += edge_light * edge_reflection * (
		0.10 + charge * 0.13 + active * 0.12 + confirm * 0.18
	);

	float landing = exp(-pow((y - 0.82) / 0.22, 2.0)) *
		smoothstep(0.0, 0.08, landing_pulse);
	surface += vec3(0.16, 0.18, 0.38) * landing;

	COLOR = vec4(surface, 1.0);
}
