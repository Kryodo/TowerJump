shader_type canvas_item;

instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// A darker enamel cap with a clear front-to-back value shift.
	vec3 upper = vec3(0.285, 0.185, 0.405);
	vec3 lower = vec3(0.125, 0.075, 0.205);
	vec3 surface = mix(upper, lower, smoothstep(0.04, 0.96, y));

	// Crisp upper bevel, a restrained broad reflection, and a narrow specular
	// sweep establish a polished surface without turning it pastel.
	float upper_bevel = 1.0 - smoothstep(0.0, 0.19, y);
	surface += vec3(0.19, 0.135, 0.27) * upper_bevel * 0.42;

	float broad_gloss = exp(
		-pow((x - 0.31) / 0.40, 2.0)
		-pow((y - 0.24) / 0.34, 2.0)
	);
	surface += vec3(0.095, 0.065, 0.145) * broad_gloss * 0.40;

	float specular_sweep = exp(
		-pow((y - (0.18 + x * 0.045)) / 0.052, 2.0)
	) * smoothstep(0.035, 0.16, x)
	  * (1.0 - smoothstep(0.83, 0.97, x));
	surface += vec3(0.34, 0.27, 0.46) * specular_sweep * 0.30;

	// Bevel darkening and side falloff make the top read as a thin hard cap.
	float side_edge = min(x, 1.0 - x);
	float side_bevel = 1.0 - smoothstep(0.0, 0.075, side_edge);
	surface *= 1.0 - side_bevel * 0.27;
	float front_falloff = smoothstep(0.68, 1.0, y);
	surface *= 1.0 - front_falloff * 0.20;

	float landing = exp(-pow((y - 0.72) / 0.24, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	surface += vec3(0.13, 0.15, 0.31) * landing;

	COLOR = vec4(surface, 1.0);
}
