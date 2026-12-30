shader_type canvas_item;
render_mode unshaded;

instance uniform float platform_height = 28.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;
instance uniform float dissolve_phase = 0.0;
instance uniform float charge_signal: hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float fbm2(vec2 p) {
	float value = noise2(p) * 0.5;
	p *= 2.03;
	value += noise2(p) * 0.25;
	p *= 2.01;
	value += noise2(p) * 0.125;
	return value / 0.875;
}

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);
	float time = TIME;
	float phase = time * 0.42 + dissolve_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// A soft gel-like energy body: broad clouds and slower currents remain
	// visible through the material instead of being confined to a neon rim.
	vec2 body_uv = vec2(x * 5.0, y * 3.2);
	float warp_a = fbm2(body_uv * 0.68 + vec2(phase * 0.10, -phase * 0.07));
	float warp_b = fbm2(body_uv * 0.82 + vec2(-phase * 0.08, phase * 0.06));
	vec2 warped = body_uv + (vec2(warp_a, warp_b) - 0.5) * 0.88;

	float cloud_a = fbm2(warped * vec2(0.86, 0.92) + vec2(-phase * 0.11, phase * 0.045));
	float cloud_b = fbm2(warped * vec2(1.72, 1.88) + vec2(phase * 0.16, -phase * 0.12));
	float cloud_c = fbm2(warped * vec2(3.0, 3.35) + vec2(-phase * 0.25, phase * 0.19));
	float cloud_volume = smoothstep(0.26, 0.76, cloud_a * 0.50 + cloud_b * 0.34 + cloud_c * 0.16);

	vec3 idle_deep = vec3(0.010, 0.006, 0.035);
	vec3 idle_shell = vec3(0.055, 0.020, 0.145);
	vec3 idle_light = vec3(0.42, 0.16, 0.90);
	vec3 active_deep = vec3(0.004, 0.025, 0.085);
	vec3 active_shell = vec3(0.012, 0.105, 0.30);
	vec3 active_light = vec3(0.10, 0.78, 1.42);

	vec3 deep_color = mix(idle_deep, active_deep, charge);
	vec3 shell_color = mix(idle_shell, active_shell, charge);
	vec3 energy_color = mix(idle_light, active_light, charge);
	float upper_volume = 1.0 - smoothstep(0.28, 0.58, y);
	float inner_glow = exp(-pow((y - 0.34) / 0.44, 2.0));

	vec3 color = mix(deep_color, shell_color, 0.32 + cloud_volume * 0.30);
	color += energy_color * cloud_volume * (0.07 + upper_volume * 0.12);
	color += mix(vec3(0.22, 0.075, 0.54), vec3(0.045, 0.48, 0.92), charge)
		* inner_glow * (0.10 + cloud_a * 0.08);

	// Broad reflections add a tactile, glossy surface without a hard bevel
	// or a continuous neon outline.
	float gloss_curve = y - (0.105 + 0.025 * sin(x * 6.0 - phase * 0.48));
	float gloss_arc = exp(-pow(gloss_curve / 0.075, 2.0))
		* smoothstep(0.04, 0.22, x)
		* (1.0 - smoothstep(0.72, 0.96, x));
	float gloss_patch = exp(-pow((x - 0.24) / 0.22, 2.0)
		- pow((y - 0.14) / 0.10, 2.0));
	color += mix(vec3(0.72, 0.48, 1.18), vec3(0.46, 1.05, 1.52), charge)
		* (gloss_arc * 0.12 + gloss_patch * 0.12);

	// Soft internal current rolls through the body and subtly brightens the
	// top landing surface as the platform charges.
	float current_field = fbm2(vec2(
		x * 4.1 - phase * 0.30 + cloud_a * 0.45,
		y * 2.7 + phase * 0.18
	));
	float soft_current = smoothstep(0.52, 0.82, current_field)
		* (0.28 + cloud_volume * 0.72);
	color += energy_color * soft_current * (0.10 + upper_volume * 0.10);

	float surface_bloom = exp(-pow((y - 0.035) / 0.16, 2.0))
		* (0.60 + cloud_volume * 0.40);
	color += energy_color * surface_bloom * 0.10;

	// Landing ripples travel through the material itself.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.17, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.22, 0.12, 0.62), vec3(0.20, 0.92, 1.38), charge)
		* landing_wave * 0.22;

	// Disintegration is structural, not a transparency gradient: broad
	// currents carve the boundary into vertical streamers, while a second
	// noise scale breaks those streamers into disconnected energy remnants.
	float macro_edge = fbm2(vec2(
		x * 4.8 + phase * 0.22,
		y * 1.25 - phase * 0.15
	));
	float medium_edge = fbm2(vec2(
		x * 12.5 - phase * 0.34,
		y * 3.1 + phase * 0.24
	));
	float edge_line = 0.43
		+ (macro_edge - 0.5) * 0.20
		+ (medium_edge - 0.5) * 0.12;

	float breakup_zone = smoothstep(edge_line - 0.035, edge_line + 0.12, y);
	float depth = clamp((y - edge_line) / max(1.0 - edge_line, 0.001), 0.0, 1.0);
	float strand_field = noise2(vec2(
		x * 31.0 + macro_edge * 4.2 - phase * 0.48,
		y * 2.8 - phase * 0.26
	));
	float fragment_field = noise2(vec2(
		x * 67.0 + medium_edge * 2.4 + phase * 0.38,
		y * 15.0 - phase * 0.56
	));
	float structure = strand_field * 0.72 + fragment_field * 0.28;
	float survival_threshold = mix(0.18, 0.76, pow(depth, 0.92));
	float surviving_energy = smoothstep(
		survival_threshold,
		survival_threshold + 0.105,
		structure
	);
	float alpha = mix(1.0, surviving_energy, breakup_zone);

	// Energy catches on the broken edges and streamer tips; isolated glints
	// continue the transition into the existing soft resonance cloud.
	float fragment_edge = exp(-pow((structure - survival_threshold) / 0.095, 2.0));
	float strand_tips = smoothstep(0.62, 0.88, strand_field) * breakup_zone;
	float fragment_sparkle = smoothstep(0.80, 0.94, fragment_field)
		* breakup_zone * (1.0 - depth * 0.42);
	vec3 remnant_tint = mix(vec3(0.42, 0.17, 1.15), vec3(0.12, 0.82, 1.48), charge);
	color += remnant_tint * fragment_edge * breakup_zone * 0.18;
	color += remnant_tint * strand_tips * 0.20;
	color += vec3(0.58, 0.78, 1.32) * fragment_sparkle * 0.24;

	float dissolve_haze = exp(-pow((y - edge_line) / 0.23, 2.0));
	color += remnant_tint * dissolve_haze * 0.065;

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
