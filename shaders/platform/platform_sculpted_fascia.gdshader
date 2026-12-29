shader_type canvas_item;

instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// The front wall is deliberately much darker than the enamel cap.
	vec3 upper = vec3(0.105, 0.062, 0.17);
	vec3 middle = vec3(0.044, 0.027, 0.078);
	vec3 lower = vec3(0.014, 0.010, 0.027);
	vec3 face = mix(upper, middle, smoothstep(0.04, 0.48, y));
	face = mix(face, lower, smoothstep(0.58, 1.0, y));

	// A defined upper bevel catches a fine violet reflection; the lower bevel
	// falls into shadow. The edge facets are intentionally harder than the cap.
	float upper_lip = exp(-pow((y - 0.035) / 0.040, 2.0));
	face += vec3(0.17, 0.105, 0.25) * upper_lip * 0.38;

	float lower_bevel = exp(-pow((y - 0.91) / 0.065, 2.0));
	face += vec3(0.055, 0.035, 0.09) * lower_bevel * 0.22;

	float side_edge = min(x, 1.0 - x);
	float end_facet = 1.0 - smoothstep(0.0, 0.105, side_edge);
	face *= 1.0 - end_facet * 0.42;

	float landing = exp(-pow((y - 0.48) / 0.30, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	face += vec3(0.045, 0.065, 0.16) * landing;

	COLOR = vec4(face, 1.0);
}
