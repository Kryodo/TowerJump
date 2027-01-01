shader_type canvas_item;

uniform float gloss_strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	float vertical = clamp(uv.y, 0.0, 1.0);

	// A readable lavender crown with broad, graphic light and shadow planes.
	vec3 crown_light = vec3(0.78, 0.61, 0.98);
	vec3 crown_mid = vec3(0.54, 0.35, 0.81);
	vec3 crown_shadow = vec3(0.32, 0.17, 0.53);
	vec3 surface = mix(crown_light, crown_mid, smoothstep(0.12, 0.78, vertical));
	surface = mix(surface, crown_shadow, smoothstep(0.62, 1.0, vertical));

	float upper_gloss = 1.0 - smoothstep(0.04, 0.40, vertical);
	surface += vec3(0.82, 0.66, 1.05) * upper_gloss * gloss_strength * 0.17;

	// One large soft highlight keeps the surface lively without tiny details.
	float broad_highlight = exp(-pow((vertical - 0.22) / 0.42, 2.0));
	float highlight_shape = 0.84 + 0.16 * (
		1.0 - smoothstep(0.0, 0.76, abs(uv.x - 0.35))
	);
	surface += vec3(0.48, 0.34, 0.67) * broad_highlight
		* highlight_shape * gloss_strength * 0.12;

	float warm_bounce = exp(-pow((uv.x - 0.82) / 0.40, 2.0)
		- pow((vertical - 0.72) / 0.46, 2.0));
	surface += vec3(0.92, 0.37, 0.44) * warm_bounce * gloss_strength * 0.12;

	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shading = 1.0 - smoothstep(0.0, 0.13, side_edge);
	surface *= 1.0 - side_shading * 0.08;

	COLOR = vec4(surface, 1.0);
}