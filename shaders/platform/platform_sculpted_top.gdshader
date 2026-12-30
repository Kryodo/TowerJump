shader_type canvas_item;

instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// A rich violet enamel top, with a clear but restrained falloff toward
	// the near edge where the material rolls into the darker body.
	vec3 upper = vec3(0.345, 0.205, 0.49);
	vec3 middle = vec3(0.255, 0.145, 0.375);
	vec3 lower = vec3(0.155, 0.082, 0.245);
	vec3 surface = mix(upper, middle, smoothstep(0.06, 0.58, y));
	surface = mix(surface, lower, smoothstep(0.55, 1.0, y));

	// A crisp back bevel and a narrower specular sweep replace the broad,
	// bright wash from the earlier version.
	float back_bevel = exp(-pow((y - 0.075) / 0.042, 2.0));
	surface += vec3(0.24, 0.16, 0.35) * back_bevel * 0.40;

	float broad_gloss = exp(
		-pow((x - 0.31) / 0.43, 2.0)
		-pow((y - 0.24) / 0.28, 2.0)
	);
	surface += vec3(0.105, 0.065, 0.16) * broad_gloss * 0.30;

	float specular_sweep = exp(
		-pow((y - (0.19 + x * 0.055)) / 0.034, 2.0)
	) * smoothstep(0.045, 0.16, x)
	  * (1.0 - smoothstep(0.82, 0.96, x));
	surface += vec3(0.42, 0.32, 0.58) * specular_sweep * 0.34;

	// Harder chamfered ends and a darkened front roll give the crown a
	// defined silhouette while keeping the main surface continuous.
	float side_edge = min(x, 1.0 - x);
	float side_bevel = 1.0 - smoothstep(0.0, 0.065, side_edge);
	surface *= 1.0 - side_bevel * 0.30;

	float front_roll = smoothstep(0.83, 1.0, y);
	surface *= 1.0 - front_roll * 0.24;
	float front_lip = exp(-pow((y - 0.86) / 0.045, 2.0));
	surface += vec3(0.13, 0.085, 0.21) * front_lip * 0.30;

	float landing = exp(-pow((y - 0.76) / 0.22, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	surface += vec3(0.12, 0.15, 0.31) * landing;

	COLOR = vec4(surface, 1.0);
}
