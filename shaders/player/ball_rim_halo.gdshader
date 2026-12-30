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

	vec2 radial = vec2(cos(angle), sin(angle));
	vec2 travel_direction = normalize(motion_direction + vec2(0.00001, -0.00001));
	float motion_amount = clamp(motion_strength, 0.0, 1.0);
	float trailing_weight = dot(radial, -travel_direction);
	float slow_current = sin(angle * 2.0 + time * 0.42 + sin(angle * 3.0 - time * 0.30));
	float soft_wobble = sin(angle * 3.0 + time * 0.62) * 0.012
		+ sin(angle * 5.0 - time * 0.44 + 0.8) * 0.007
		+ sin(angle * 4.0 - time * 0.52) * 0.009
		+ sin(angle * 7.0 + time * 0.37) * 0.005
		- trailing_weight * motion_amount * 0.014;
	float outside_distance = max(d - body_radius + soft_wobble, 0.0);
	float inner_wrap = exp(-pow((d - body_radius * 0.86) / 0.24, 2.0));
	float near_cloud = exp(-pow(outside_distance / 0.13, 2.0));
	float wide_cloud = exp(-pow(outside_distance / 0.30, 2.0));
	float flow = 0.5 + 0.5 * sin(angle * 3.0 - time * 0.72
		+ sin(angle * 2.0 + time * 0.34));
	float feather_flow = 0.5 + 0.5 * sin(angle * 5.0 - time * 0.82
		+ sin(angle * 2.0 + time * 0.31));
	float wispy_band = exp(-pow((outside_distance
		- (0.16 + slow_current * 0.020 + trailing_weight * motion_amount * 0.018)) / 0.12, 2.0))
		* (0.35 + feather_flow * 0.65);
	float far_haze = exp(-pow((outside_distance - 0.28) / 0.20, 2.0))
		* (0.45 + flow * 0.20);
	float strength = (near_cloud * 0.19 + wide_cloud * 0.11 + inner_wrap * 0.075
		+ wispy_band * 0.055 + far_haze * 0.025)
		* (0.82 + flow * 0.18)
		* (1.0 + trailing_weight * motion_amount * 0.08)
		* rim_breath
		* (1.0 + clamp(landing_anticipation, 0.0, 1.0) * 0.24
		+ clamp(landing_confirmation, 0.0, 1.0) * 0.52
		+ combo_energy * 0.14);
	strength = clamp(strength, 0.0, 0.46);

	vec3 glow_color = palette_mode == 1
		? vec3(0.52, 0.12, 1.12)
		: vec3(0.035, 0.52, 1.18);
	vec3 secondary_color = palette_mode == 1
		? vec3(0.20, 0.72, 1.42)
		: vec3(0.18, 0.95, 1.50);
	vec3 color = mix(glow_color, secondary_color, flow * 0.24);
	color += secondary_color * wispy_band * 0.08;
	color = mix(color, combo_tint, combo_energy * 0.13);
	color += combo_tint * combo_energy * wide_cloud * 0.04;
	COLOR = vec4(color, strength);
}
