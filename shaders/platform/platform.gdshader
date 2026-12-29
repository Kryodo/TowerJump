shader_type canvas_item;

instance uniform float platform_height = 30.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// Underbody material: enough violet to read against the navy background,
	// darker toward the lower edge so the shallow facets have real contrast.
	vec3 upper_side = vec3(0.19, 0.105, 0.31);
	vec3 mid_side = vec3(0.095, 0.050, 0.17);
	vec3 lower_side = vec3(0.035, 0.020, 0.070);
	vec3 body = mix(upper_side, mid_side, smoothstep(0.18, 0.72, y));
	body = mix(body, lower_side, smoothstep(0.72, 1.0, y));

	// A muted side reflection gives the body a tactile finish without
	// pretending the whole silhouette is one flat, glossy plane.
	float side_glint = exp(-pow((x - 0.22) / 0.30, 2.0)) *
		exp(-pow((y - 0.52) / 0.32, 2.0));
	body += vec3(0.12, 0.07, 0.19) * side_glint * 0.22;

	float landing_wave = exp(-pow((y - landing_pulse) / 0.11, 2.0)) *
		smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.08, 0.10, 0.25) * landing_wave;

	COLOR = vec4(body, 1.0);
}
