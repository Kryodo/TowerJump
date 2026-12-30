shader_type canvas_item;

instance uniform float platform_width = 220.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// Saturated violet enamel darkens decisively toward the underside.
	vec3 crown = vec3(0.235, 0.135, 0.345);
	vec3 upper_side = vec3(0.145, 0.078, 0.225);
	vec3 lower_side = vec3(0.068, 0.035, 0.115);
	vec3 underside = vec3(0.020, 0.011, 0.038);
	vec3 body = mix(crown, upper_side, smoothstep(0.06, 0.37, y));
	body = mix(body, lower_side, smoothstep(0.34, 0.78, y));
	body = mix(body, underside, smoothstep(0.76, 1.0, y));

	// A thin shoulder reflection defines the sculpted upper roll.
	float shoulder = exp(-pow((y - 0.075) / 0.055, 2.0));
	float shoulder_mask = smoothstep(0.025, 0.15, x)
		* (1.0 - smoothstep(0.84, 0.98, x));
	body += vec3(0.20, 0.125, 0.31) * shoulder * shoulder_mask * 0.34;

	// One controlled enamel reflection gives the side some curvature without
	// lifting the entire material into a washed-out purple.
	float broad_reflection = exp(
		-pow((x - 0.30) / 0.34, 2.0)
		-pow((y - 0.36) / 0.20, 2.0)
	);
	body += vec3(0.075, 0.042, 0.13) * broad_reflection * 0.44;

	// The short end facets and lower roll supply harder value breaks.
	float side_edge = min(x, 1.0 - x);
	float end_facet = 1.0 - smoothstep(0.0, 0.085, side_edge);
	body *= 1.0 - end_facet * 0.31;
	float lower_roll = smoothstep(0.82, 1.0, y);
	body *= 1.0 - lower_roll * 0.26;

	float landing = exp(-pow((y - 0.80) / 0.19, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.075, 0.105, 0.23) * landing;

	COLOR = vec4(body, 1.0);
}
