shader_type canvas_item;

instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// The landing face is deliberately lighter than the side body. It should
	// read as a broad glossy surface, not a dark stripe or separate metal plate.
	vec3 top_base = vec3(0.34, 0.205, 0.54);
	vec3 top_shadow = vec3(0.20, 0.105, 0.36);
	vec3 surface = mix(top_base, top_shadow, smoothstep(0.18, 1.0, y));

	// Broad, soft reflection with a brighter centre and a long feathered edge.
	float gloss = exp(-pow((x - 0.38) / 0.42, 2.0)) *
		exp(-pow((y - 0.28) / 0.25, 2.0));
	float gloss_sweep = exp(-pow((y - (0.12 + x * 0.10)) / 0.085, 2.0));
	surface += vec3(0.24, 0.17, 0.34) * gloss * 0.72;
	surface += vec3(0.27, 0.20, 0.40) * gloss_sweep * 0.36;

	// A restrained brighter corner catches light, like a softly polished
	// enamel surface in a premium casual arcade game.
	float corner_glint = exp(-pow((x - 0.16) / 0.12, 2.0)) *
		exp(-pow((y - 0.18) / 0.18, 2.0));
	surface += vec3(0.18, 0.15, 0.24) * corner_glint * 0.20;

	float landing = exp(-pow((y - 0.88) / 0.24, 2.0)) *
		smoothstep(0.0, 0.08, landing_pulse);
	surface += vec3(0.13, 0.16, 0.32) * landing;

	COLOR = vec4(surface, 1.0);
}
