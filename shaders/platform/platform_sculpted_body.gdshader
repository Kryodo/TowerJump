shader_type canvas_item;

instance uniform float platform_width = 220.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// Outer sculpted enamel shell, sampled across one continuous curved body.
	vec3 top = vec3(0.39, 0.25, 0.56);
	vec3 upper_mid = vec3(0.29, 0.17, 0.43);
	vec3 lower_mid = vec3(0.18, 0.105, 0.29);
	vec3 underside = vec3(0.105, 0.060, 0.16);
	vec3 body = mix(top, upper_mid, smoothstep(0.0, 0.25, y));
	body = mix(body, lower_mid, smoothstep(0.28, 0.72, y));
	body = mix(body, underside, smoothstep(0.70, 1.0, y));

	// The body retains a broad, soft reflection along the upper shoulder.
	float shoulder_light = exp(-pow((y - 0.12) / 0.16, 2.0));
	float side_reflection = exp(-pow((x - 0.22) / 0.30, 2.0))
		* exp(-pow((y - 0.50) / 0.34, 2.0));
	body += vec3(0.16, 0.105, 0.22) * shoulder_light * 0.26;
	body += vec3(0.08, 0.05, 0.13) * side_reflection * 0.24;

	// Darken the lower contour to create the subtle floating side wall.
	float lower_roll = smoothstep(0.78, 1.0, y);
	body *= 1.0 - lower_roll * 0.12;

	float landing = exp(-pow((y - 0.82) / 0.20, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.12, 0.16, 0.34) * landing;

	COLOR = vec4(body, 1.0);
}
