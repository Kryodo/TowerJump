shader_type canvas_item;
render_mode blend_add;

uniform int palette_mode = 0;
uniform float rim_breath = 1.0;
uniform float landing_anticipation = 0.0;
uniform float landing_confirmation = 0.0;
uniform float combo_energy = 0.0;
uniform vec3 combo_tint = vec3(0.24, 1.02, 1.42);
uniform float body_radius : hint_range(0.55, 0.90, 0.001) = 0.755;
uniform vec2 motion_direction = vec2(0.0, -1.0);
uniform float motion_strength = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float angle = atan(p.y, p.x);
	float time = TIME;
	vec2 radial = normalize(p + vec2(0.00001, 0.00001));
	vec2 travel_direction = normalize(motion_direction + vec2(0.00001, 0.00001));
	float movement = clamp(motion_strength, 0.0, 0.65);
	float trailing_weight = max(dot(radial, -travel_direction), 0.0);
	float leading_weight = max(dot(radial, travel_direction), 0.0);
	float wind_fan = trailing_weight * movement;

	// Overlapping slow currents give the aura a circulating, feather-like edge.
	float current_a = sin(angle * 2.0 - time * 0.72
		+ sin(angle * 3.0 + time * 0.26) * 0.52);
	float current_b = sin(angle * 3.0 + time * 0.48
		+ sin(angle * 2.0 - time * 0.38) * 0.46);
	float soft_wobble = sin(angle * 3.0 + time * 0.62) * 0.012
		+ sin(angle * 5.0 - time * 0.44 + 0.8) * 0.007
		+ sin(angle * 2.0 + time * 0.31) * 0.012
		- wind_fan * 0.018;
	float outside_distance = max(
		d - body_radius + soft_wobble - wind_fan * 0.10 + leading_weight * movement * 0.018,
		0.0
	);

	float inner_wrap = exp(-pow((d - body_radius * 0.86) / 0.24, 2.0));
	float near_cloud = exp(-pow(outside_distance / 0.13, 2.0));
	float wide_cloud = exp(-pow(outside_distance / 0.30, 2.0));
	float flow = 0.5 + 0.5 * sin(angle * 3.0 - time * 0.72
		+ sin(angle * 2.0 + time * 0.34));

	// Two broad, wandering layers create the impression of color flowing around the shell.
	float current_a_radius = 0.15 + current_a * 0.030 + wind_fan * 0.12;
	float current_b_radius = 0.29 + current_b * 0.045 + wind_fan * 0.20;
	float current_a_band = exp(-pow((outside_distance - current_a_radius) / 0.15, 2.0));
	float current_b_band = exp(-pow((outside_distance - current_b_radius) / 0.21, 2.0));
	float current_a_gate = 0.48 + 0.52 * (
		0.5 + 0.5 * sin(angle * 4.0 - time * 0.88 + current_b * 0.72)
	);
	float current_b_gate = 0.42 + 0.58 * (
		0.5 + 0.5 * sin(angle * 3.0 + time * 0.56 + current_a * 0.64)
	);
	float flowing_layers = current_a_band * current_a_gate * 0.070
		+ current_b_band * current_b_gate * 0.050;

	float strength = (
		near_cloud * 0.19
		+ wide_cloud * 0.12
		+ inner_wrap * 0.075
		+ flowing_layers
	) * (0.80 + flow * 0.20)
		* (1.0 + wind_fan * 0.15)
		* rim_breath
		* (1.0 + clamp(landing_anticipation, 0.0, 1.0) * 0.24
		+ clamp(landing_confirmation, 0.0, 1.0) * 0.52
		+ combo_energy * 0.14);
	strength = clamp(strength, 0.0, 0.46);

	// A continuous cyan-blue-violet-magenta palette travels around the orb.
	vec3 cyan_color = palette_mode == 1
		? vec3(0.18, 0.88, 1.55)
		: vec3(0.08, 1.02, 1.62);
	vec3 blue_color = palette_mode == 1
		? vec3(0.28, 0.56, 1.65)
		: vec3(0.16, 0.58, 1.72);
	vec3 violet_color = palette_mode == 1
		? vec3(0.88, 0.25, 1.68)
		: vec3(0.70, 0.28, 1.62);
	vec3 magenta_color = palette_mode == 1
		? vec3(1.38, 0.24, 1.20)
		: vec3(1.18, 0.24, 1.12);

	float palette_phase = fract(
		angle / 6.2831853
		- time * 0.075
		+ current_a * 0.045
		+ outside_distance * 0.075
		- wind_fan * 0.055
	);
	float palette_segment = palette_phase * 4.0;
	vec3 circulating_color;
	if (palette_segment < 1.0) {
		circulating_color = mix(cyan_color, blue_color, palette_segment);
	} else if (palette_segment < 2.0) {
		circulating_color = mix(blue_color, violet_color, palette_segment - 1.0);
	} else if (palette_segment < 3.0) {
		circulating_color = mix(violet_color, magenta_color, palette_segment - 2.0);
	} else {
		circulating_color = mix(magenta_color, cyan_color, palette_segment - 3.0);
	}

	vec3 base_color = palette_mode == 1
		? vec3(0.52, 0.12, 1.12)
		: vec3(0.035, 0.52, 1.18);
	float color_mix = clamp(0.34 + flowing_layers * 3.8 + wind_fan * 0.14, 0.0, 0.82);
	vec3 color = mix(base_color, circulating_color, color_mix);
	color = mix(color, combo_tint, combo_energy * 0.13);
	color += combo_tint * combo_energy * wide_cloud * 0.04;
	COLOR = vec4(color, strength);
}
