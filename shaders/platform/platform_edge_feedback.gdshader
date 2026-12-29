shader_type canvas_item;

instance uniform float platform_width = 220.0;
instance uniform float platform_height = 38.0;
instance uniform float approach_charge = 0.0;
instance uniform float approach_target_x = 0.5;
instance uniform float landing_confirm = 0.0;
instance uniform float activated = 0.0;
instance uniform float idle_sheen_progress = -1.0;

float vein(float x, float y, float center_y, float amplitude, float frequency, float phase, float thickness) {
	float path = center_y + sin(x * frequency + phase) * amplitude;
	path += sin(x * frequency * 0.43 + phase * 1.7) * amplitude * 0.34;
	return exp(-pow(abs(y - path) / thickness, 2.0));
}

void fragment() {
	float x = clamp(UV.x, 0.0, 1.0);
	float y = clamp(UV.y, 0.0, 1.0);
	float charge = clamp(approach_charge, 0.0, 1.0);
	float active = clamp(activated, 0.0, 1.0);
	float confirm = clamp(landing_confirm, 0.0, 1.0);
	float target = clamp(approach_target_x, 0.02, 0.98);

	float main_vein = vein(x, y, 0.34, 0.055, 8.0, 0.6, 0.012);
	float middle_vein = vein(x, y, 0.58, 0.075, 6.1, 2.0, 0.010);
	float lower_vein = vein(x, y, 0.78, 0.035, 10.4, 4.1, 0.009);
	float branch_a = vein(x, y, 0.48, 0.12, 4.2, 1.3, 0.006);
	float branch_b = vein(x, y, 0.69, 0.09, 5.4, 3.2, 0.006);
	float current = max(max(main_vein * 0.76, middle_vein * 0.60),
		max(lower_vein * 0.42, max(branch_a * 0.26, branch_b * 0.24)));

	// Existing bilateral targeting is retained, but now energizes currents
	// inside the material rather than filling a separate light strip.
	float left_front = target * charge;
	float right_front = target + (1.0 - target) * (1.0 - charge);
	float front_softness = 0.075;
	float left_reached = 1.0 - smoothstep(left_front - front_softness, left_front + front_softness, x);
	float right_reached = smoothstep(right_front - front_softness, right_front + front_softness, x);
	float charge_field = max(left_reached, right_reached) * charge;

	float sheen_active = step(0.0, idle_sheen_progress) * (1.0 - step(1.0, idle_sheen_progress));
	float sheen_position = mix(-0.15, 1.15, clamp(idle_sheen_progress, 0.0, 1.0));
	float idle_sheen = exp(-pow((x - sheen_position) / 0.16, 2.0)) * sheen_active;

	float energy = 0.11 + charge_field * 0.82 + active * 0.52 + idle_sheen * 0.20;
	float color_shift = clamp(charge_field * 0.86 + active * 0.92, 0.0, 1.0);
	vec3 violet = vec3(0.72, 0.22, 1.35);
	vec3 cyan = vec3(0.10, 1.48, 2.45);
	vec3 energy_color = mix(violet, cyan, color_shift);

	float broad_current = max(main_vein, max(middle_vein, lower_vein));
	float glow = max(broad_current, current * 0.70) * energy;
	float diffuse = charge_field * 0.13 + active * 0.10 + idle_sheen * 0.05;
	float alpha = clamp(glow * (0.30 + energy * 0.25) + diffuse, 0.0, 0.56);
	vec3 final_color = energy_color * (0.46 + current * 0.68);
	final_color = mix(final_color, vec3(1.45, 1.65, 1.95), confirm);
	alpha = max(alpha, confirm * 0.50);
	COLOR = vec4(final_color, alpha);
}
