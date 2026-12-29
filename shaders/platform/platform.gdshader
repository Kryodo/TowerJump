shader_type canvas_item;

instance uniform float platform_height = 30.0;
uniform float reflection_height = 5.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float pixel_y = uv.y * platform_height;

	// A soft indigo-violet shell gives the platform a little more warmth and
	// physical presence while keeping the overall scene dark.
	vec3 upper_body = vec3(0.052, 0.034, 0.112);
	vec3 lower_body = vec3(0.010, 0.008, 0.030);
	float body_gradient = smoothstep(2.0, platform_height, pixel_y);
	vec3 body = mix(upper_body, lower_body, body_gradient);

	// Broad violet bounce light melts across the upper body; cyan remains a
	// restrained reflected accent rather than a second competing surface.
	float violet_reflection = 1.0 - smoothstep(
		0.0,
		reflection_height * 2.6,
		pixel_y
	);
	body += vec3(0.30, 0.10, 0.62) * violet_reflection * 0.24;
	float cyan_reflection = 1.0 - smoothstep(
		0.0,
		reflection_height * 2.0,
		pixel_y
	);
	body += vec3(0.0, 0.18, 0.32) * cyan_reflection * 0.06;

	// A wide, quiet bevel highlight gives the top deck a rounded, glossy read.
	float top_bevel = 1.0 - smoothstep(0.0, 2.8, pixel_y);
	body += vec3(0.34, 0.25, 0.55) * top_bevel * 0.24;

	// The underside darkens gradually, allowing the separate shadow lip to
	// ground the platform without creating a hard horizontal band.
	float underside = smoothstep(
		platform_height - 5.0,
		platform_height,
		pixel_y
	);
	body *= 1.0 - underside * 0.34;

	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shade = 1.0 - smoothstep(0.0, 0.075, side_edge);
	body *= 1.0 - side_shade * 0.14;

	// The landing wave stays inside the body and fades softly.
	float wave_position = landing_pulse;
	float wave_outer = 1.0 - smoothstep(
		0.04,
		0.20,
		abs(pixel_y / max(platform_height, 0.001) - wave_position)
	);
	float wave_core = 1.0 - smoothstep(
		0.01,
		0.06,
		abs(pixel_y / max(platform_height, 0.001) - wave_position)
	);
	float wave = wave_outer * 0.35 + wave_core * 0.65;
	wave *= smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.055, 0.12, 0.30) * wave;

	COLOR = vec4(body, 1.0);
}
