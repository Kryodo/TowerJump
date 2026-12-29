shader_type canvas_item;

instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// The top face carries the SVG's bright violet enamel gradient.
	vec3 top_color = vec3(0.56, 0.39, 0.73);
	vec3 lower_color = vec3(0.34, 0.22, 0.50);
	vec3 surface = mix(top_color, lower_color, smoothstep(0.02, 0.98, y));

	// Broad glossy reflection and the long, soft specular sweep from the art.
	float broad_gloss = exp(
		-pow((x - 0.36) / 0.48, 2.0)
		-pow((y - 0.27) / 0.31, 2.0)
	);
	float sweep = exp(
		-pow((y - (0.17 + x * 0.12)) / 0.095, 2.0)
	) * smoothstep(0.02, 0.14, x)
	  * (1.0 - smoothstep(0.80, 0.98, x));
	float soft_edge = min(min(x, 1.0 - x), min(y, 1.0 - y));
	float bevel = 1.0 - smoothstep(0.0, 0.075, soft_edge);
	surface += vec3(0.28, 0.21, 0.39) * broad_gloss * 0.65;
	surface += vec3(0.34, 0.27, 0.45) * sweep * 0.44;
	surface *= 1.0 - bevel * 0.09;

	// The inlay's violet light subtly reflects into the near edge of the top.
	float near_edge = exp(-pow((y - 0.10) / 0.12, 2.0));
	surface += vec3(0.10, 0.045, 0.22) * near_edge * 0.24;

	float landing = exp(-pow((y - 0.82) / 0.23, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	surface += vec3(0.16, 0.18, 0.38) * landing;

	COLOR = vec4(surface, 1.0);
}
