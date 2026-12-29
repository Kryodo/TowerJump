shader_type canvas_item;

varying vec2 platform_local_position;

instance uniform float platform_width = 220.0;
instance uniform float platform_height = 35.0;
instance uniform float edge_height = 5.0;
instance uniform float edge_top = -9.0;
instance uniform float approach_charge = 0.0;
instance uniform float approach_target_x = 0.5;
instance uniform float landing_confirm = 0.0;
instance uniform float activated = 0.0;
instance uniform float idle_sheen_progress = -1.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void vertex() {
	platform_local_position = VERTEX.xy;
}

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// One continuous violet enamel surface transitions from a lit upper
	// landing area into a softly shaded, shallow underside.
	vec3 top_color = vec3(0.35, 0.22, 0.55);
	vec3 mid_color = vec3(0.27, 0.15, 0.43);
	vec3 lower_color = vec3(0.13, 0.075, 0.23);
	vec3 bottom_color = vec3(0.075, 0.042, 0.14);
	vec3 surface = mix(top_color, mid_color, smoothstep(0.10, 0.48, y));
	surface = mix(surface, lower_color, smoothstep(0.50, 0.83, y));
	surface = mix(surface, bottom_color, smoothstep(0.82, 1.0, y));

	// Broad, cartoon-readable enamel reflection integrated into the material.
	float gloss_blob = exp(
		-pow((x - 0.34) / 0.43, 2.0)
		-pow((y - 0.29) / 0.25, 2.0)
	);
	float gloss_sweep = exp(
		-pow((y - (0.15 + x * 0.065)) / 0.075, 2.0)
	) * smoothstep(0.02, 0.14, x)
	  * (1.0 - smoothstep(0.78, 0.96, x));
	float side_reflection = exp(
		-pow((x - 0.18) / 0.24, 2.0)
		-pow((y - 0.56) / 0.34, 2.0)
	);
	surface += vec3(0.27, 0.20, 0.39) * gloss_blob * 0.68;
	surface += vec3(0.31, 0.23, 0.44) * gloss_sweep * 0.48;
	surface += vec3(0.12, 0.075, 0.20) * side_reflection * 0.25;

	// Molded upper transition and rounded side shading are tonal changes
	// inside this same fragment, with no component seams.
	float upper_bevel = exp(-pow((y - 0.095) / 0.10, 2.0));
	float lower_bevel = smoothstep(0.76, 1.0, y);
	surface += vec3(0.13, 0.085, 0.21) * upper_bevel * 0.30;
	surface *= 1.0 - lower_bevel * 0.12;

	float side_edge = min(x, 1.0 - x);
	float side_shade = 1.0 - smoothstep(0.0, 0.045, side_edge);
	surface *= 1.0 - side_shade * 0.11;

	// The neon edge is calculated inside the same material as the body.
	float edge_y = platform_local_position.y - edge_top;
	float edge_t = edge_y / max(edge_height, 0.001);
	float edge_mask = smoothstep(0.0, 0.10, edge_t)
		* (1.0 - smoothstep(0.88, 1.0, edge_t));

	float target = clamp(approach_target_x, 0.02, 0.98);
	float charge = clamp(approach_charge, 0.0, 1.0);
	float active = clamp(activated, 0.0, 1.0);
	float confirm = clamp(landing_confirm, 0.0, 1.0);

	vec3 neutral_color = vec3(0.50, 0.19, 0.98);
	vec3 active_color = vec3(0.10, 2.15, 3.20);
	vec3 active_core = vec3(0.45, 3.15, 4.20);
	vec3 confirm_color = vec3(4.20, 4.20, 4.20);

	float left_front = target * charge;
	float right_front = target + (1.0 - target) * (1.0 - charge);
	float front_width = mix(0.024, 0.016, clamp(platform_width / 320.0, 0.0, 1.0));
	float left_fill = 1.0 - smoothstep(left_front - front_width, left_front + front_width, x);
	float right_fill = smoothstep(right_front - front_width, right_front + front_width, x);
	float fill = max(left_fill, right_fill) * charge;

	vec3 edge_color = mix(neutral_color, active_color, fill);
	float left_core = 1.0 - smoothstep(front_width * 0.35, front_width * 1.25, abs(x - left_front));
	float right_core = 1.0 - smoothstep(front_width * 0.35, front_width * 1.25, abs(x - right_front));
	float core = max(left_core, right_core) * charge;
	edge_color = mix(edge_color, active_core, core);
	edge_color = mix(edge_color, active_color, active);
	edge_color = mix(edge_color, confirm_color, confirm);

	// Violet/cyan light bleeds into the same enamel around the neon band.
	float spill = exp(-pow((edge_t - 0.42) / 1.45, 2.0));
	float spill_strength = 0.12 + charge * 0.10 + active * 0.11 + confirm * 0.12;
	surface += edge_color * spill * spill_strength * (1.0 - edge_mask * 0.35);
	surface = mix(surface, edge_color, edge_mask);

	// Preserve the original travelling idle sheen on the integrated edge.
	float idle_gate = (1.0 - charge) * (1.0 - active) * (1.0 - confirm);
	float sheen_active = step(0.0, idle_sheen_progress) * (1.0 - step(1.0, idle_sheen_progress));
	float sheen_position = mix(-0.12, 1.12, clamp(idle_sheen_progress, 0.0, 1.0));
	float sheen_axis = x - sheen_position + (clamp(edge_t, 0.0, 1.0) - 0.5) * 0.15;
	float sheen_bloom = exp(-pow(abs(sheen_axis) / 0.34, 2.0) * 1.9);
	float sheen_flow = 0.94 + 0.06 * sin(edge_t * 3.2 + idle_sheen_progress * 1.4);
	float sheen_mix = sheen_bloom * sheen_flow * 0.18 * idle_gate * sheen_active;
	surface = mix(surface, vec3(1.55, 2.35, 2.75), clamp(sheen_mix, 0.0, 0.18));

	// Landing response also belongs to this single material.
	float landing_outer = 1.0 - smoothstep(0.04, 0.24, abs(y - landing_pulse));
	float landing_core = 1.0 - smoothstep(0.012, 0.075, abs(y - landing_pulse));
	float landing_wave = (landing_outer * 0.30 + landing_core * 0.70)
		* smoothstep(0.0, 0.08, landing_pulse);
	surface += vec3(0.12, 0.15, 0.36) * landing_wave;

	COLOR = vec4(surface, 1.0);
}
