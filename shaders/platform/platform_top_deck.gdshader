shader_type canvas_item;

uniform float gloss_strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// Saturated lavender enamel gives the playable landing surface a clear read.
	vec3 top_color = vec3(0.62, 0.40, 0.84);
	vec3 mid_color = vec3(0.43, 0.24, 0.65);
	vec3 lower_color = vec3(0.27, 0.13, 0.43);
	vec3 surface = mix(top_color, mid_color, smoothstep(0.0, 0.82, vertical));
	surface = mix(surface, lower_color, smoothstep(0.52, 1.0, vertical));

	// One broad diffuse highlight, like light rolling across polished enamel.
	float broad_highlight = exp(-pow((vertical - 0.20) / 0.43, 2.0));
	float highlight_shape = 0.80 + 0.20 * (
		1.0 - smoothstep(0.0, 0.78, abs(uv.x - 0.38))
	);
	surface += vec3(0.78, 0.55, 0.96) * broad_highlight * highlight_shape
		* gloss_strength * 0.25;

	// A warm coral reflection lives in one soft corner, not as a hard stripe.
	float warm_bounce = exp(-pow((uv.x - 0.82) / 0.42, 2.0)
		- pow((vertical - 0.66) / 0.48, 2.0));
	surface += vec3(1.0, 0.36, 0.43) * warm_bounce * gloss_strength * 0.17;

	// Soft shaded perimeter preserves the rounded molded shape.
	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shading = 1.0 - smoothstep(0.0, 0.14, side_edge);
	surface *= 1.0 - side_shading * 0.08;

	COLOR = vec4(surface, 1.0);
}
