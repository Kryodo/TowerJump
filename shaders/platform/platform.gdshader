shader_type canvas_item;

instance uniform float platform_height = 26.0;
uniform float reflection_height = 3.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float pixel_y = uv.y * platform_height;

	// A deep indigo body gives the platform a readable physical surface.
	vec3 upper_body = vec3(0.026, 0.032, 0.078);
	vec3 lower_body = vec3(0.006, 0.008, 0.024);
	float body_gradient = smoothstep(2.0, platform_height, pixel_y);
	vec3 body = mix(upper_body, lower_body, body_gradient);

	// Violet is the primary reflected light; cyan remains a quieter secondary
	// bounce so the established TowerJump palette stays intact.
	float violet_reflection = 1.0 - smoothstep(
		0.0,
		reflection_height * 2.2,
		pixel_y
	);
	body += vec3(0.24, 0.075, 0.48) * violet_reflection * 0.22;
	float cyan_reflection = 1.0 - smoothstep(
		0.0,
		reflection_height * 1.5,
		pixel_y
	);
	body += vec3(0.0, 0.20, 0.34) * cyan_reflection * 0.055;

	// A soft top bevel catches the platform light without creating a hard
	// white outline or competing with the neon surface.
	float top_bevel = 1.0 - smoothstep(0.0, 1.8, pixel_y);
	body += vec3(0.28, 0.20, 0.42) * top_bevel * 0.22;

	// The underside falls away into the navy void, making the new depth lip
	// read as a separate lower layer.
	float underside = smoothstep(
		platform_height - 4.0,
		platform_height,
		pixel_y
	);
	body *= 1.0 - underside * 0.46;

	// Rounded side shading gives the body a little more volume at its ends.
	float side_edge = min(uv.x, 1.0 - uv.x);
	float side_shade = 1.0 - smoothstep(0.0, 0.055, side_edge);
	body *= 1.0 - side_shade * 0.16;

	// A subtle inner reflection moves through the body on a confirmed landing.
	float wave_position = landing_pulse;
	float wave_outer = 1.0 - smoothstep(
		0.04,
		0.18,
		abs(pixel_y / max(platform_height, 0.001) - wave_position)
	);
	float wave_core = 1.0 - smoothstep(
		0.01,
		0.055,
		abs(pixel_y / max(platform_height, 0.001) - wave_position)
	);
	float wave = wave_outer * 0.35 + wave_core * 0.65;
	float wave_presence = smoothstep(0.0, 0.08, landing_pulse);
	wave *= wave_presence;
	body += vec3(0.045, 0.10, 0.26) * wave;

	COLOR = vec4(body, 1.0);
}
