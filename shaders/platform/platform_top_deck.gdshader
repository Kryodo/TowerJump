shader_type canvas_item;

uniform float gloss_strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// Saturated lavender-plum enamel, lit from above with a broad soft transition.
	vec3 top_color = vec3(0.31, 0.19, 0.49);
	vec3 mid_color = vec3(0.22, 0.12, 0.37);
	vec3 lower_color = vec3(0.14, 0.075, 0.25);
	vec3 surface = mix(top_color, mid_color, smoothstep(0.0, 0.78, vertical));
	surface = mix(surface, lower_color, smoothstep(0.52, 1.0, vertical));

	// Wide, feathered highlight: deliberately soft, with no sharp specular streak.
	float broad_highlight = exp(-pow((vertical - 0.22) / 0.34, 2.0));
	float highlight_falloff = 0.78 + 0.22 * (
		1.0 - smoothstep(0.0, 0.58, abs(uv.x - 0.42))
	);
	surface += vec3(0.38, 0.25, 0.56) * broad_highlight * highlight_falloff
		* gloss_strength * 0.16;

	// A faint warm pink reflection makes the enamel feel playful rather than cold.
	float warm_bounce = exp(-pow((uv.x - 0.78) / 0.34, 2.0)
		- pow((vertical - 0.62) / 0.42, 2.0));
	surface += vec3(0.34, 0.12, 0.15) * warm_bounce * gloss_strength * 0.10;

	// Keep the rounded deck easy to read with a gentle shaded perimeter.
	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shading = 1.0 - smoothstep(0.0, 0.12, side_edge);
	surface *= 1.0 - side_shading * 0.10;

	COLOR = vec4(surface, 1.0);
}
