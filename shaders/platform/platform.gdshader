shader_type canvas_item;

instance uniform float platform_height = 32.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// The underside is a richer indigo-violet, with a clear gradient into
	// its shaded lower edge. The brighter enamel landing face is layered above.
	vec3 upper_side = vec3(0.22, 0.125, 0.36);
	vec3 mid_side = vec3(0.115, 0.062, 0.205);
	vec3 lower_side = vec3(0.045, 0.026, 0.095);
	vec3 body = mix(upper_side, mid_side, smoothstep(0.12, 0.68, y));
	body = mix(body, lower_side, smoothstep(0.68, 1.0, y));

	// Soft side lighting gives the body rounded volume instead of a uniform
	// dark slab. The light is broad enough to remain visible at mobile scale.
	float side_gloss = exp(-pow((x - 0.28) / 0.34, 2.0)) *
		exp(-pow((y - 0.48) / 0.34, 2.0));
	body += vec3(0.16, 0.095, 0.24) * side_gloss * 0.30;

	float lower_facet = smoothstep(0.70, 0.98, y);
	body *= 1.0 - lower_facet * 0.12;

	float landing_wave = exp(-pow((y - landing_pulse) / 0.12, 2.0)) *
		smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.10, 0.12, 0.28) * landing_wave;

	COLOR = vec4(body, 1.0);
}
