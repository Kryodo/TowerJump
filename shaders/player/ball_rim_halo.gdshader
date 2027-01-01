shader_type canvas_item;
render_mode blend_add;

uniform int palette_mode = 0;
uniform float rim_breath = 1.0;
uniform float landing_anticipation = 0.0;
uniform float landing_confirmation = 0.0;
uniform float combo_energy = 0.0;
uniform vec3 combo_tint = vec3(0.24, 1.02, 1.42);
uniform float body_radius : hint_range(0.55, 0.90, 0.001) = 0.755;
uniform vec2 trail_direction = vec2(0.0, 1.0);
uniform float trail_emission_strength = 0.0;
uniform vec3 trail_emission_color = vec3(1.16, 0.42, 1.48);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float angle = atan(p.y, p.x);
	float time = TIME;

	float soft_wobble = sin(angle * 3.0 + time * 0.62) * 0.012
		+ sin(angle * 5.0 - time * 0.44 + 0.8) * 0.007;
	float outside_distance = max(d - body_radius + soft_wobble, 0.0);
	float inner_wrap = exp(-pow((d - body_radius * 0.86) / 0.24, 2.0));
	float near_cloud = exp(-pow(outside_distance / 0.13, 2.0));
	float wide_cloud = exp(-pow(outside_distance / 0.30, 2.0));
	float flow = 0.5 + 0.5 * sin(angle * 3.0 - time * 0.72
		+ sin(angle * 2.0 + time * 0.34));
	float strength = (near_cloud * 0.19 + wide_cloud * 0.12 + inner_wrap * 0.075)
		* (0.82 + flow * 0.18)
		* rim_breath
		* (1.0 + clamp(landing_anticipation, 0.0, 1.0) * 0.24
		+ clamp(landing_confirmation, 0.0, 1.0) * 0.52
		+ combo_energy * 0.14);
	strength = clamp(strength, 0.0, 0.42);

	vec3 glow_color = palette_mode == 1
		? vec3(0.58, 0.16, 1.24)
		: vec3(0.035, 0.52, 1.18);
	vec3 secondary_color = palette_mode == 1
		? vec3(0.14, 0.84, 1.58)
		: vec3(0.18, 0.95, 1.50);
	vec3 color = mix(glow_color, secondary_color, flow * 0.24);
	color = mix(color, combo_tint, combo_energy * 0.13);
	color += combo_tint * combo_energy * wide_cloud * 0.04;

	// Match the orb's directional emission at the exact point where the trail
	// leaves the silhouette, so the rim glow and trail share one bright origin.
	vec2 emission_direction = normalize(trail_direction);
	vec2 radial_direction = vec2(cos(angle), sin(angle));
	float emission_alignment = dot(radial_direction, emission_direction);
	float emission_lobe = exp(-pow((1.0 - emission_alignment) / 0.25, 2.0));
	float emission_edge = exp(-pow(outside_distance / 0.19, 2.0))
		* smoothstep(body_radius * 0.72, body_radius * 0.98, d);
	float emission_strength = clamp(trail_emission_strength, 0.0, 1.0);
	float linked_emission = emission_lobe * emission_edge * emission_strength;
	color += trail_emission_color * linked_emission * 0.72;
	strength = clamp(strength + linked_emission * 0.26, 0.0, 0.62);

	COLOR = vec4(color, strength);
}
