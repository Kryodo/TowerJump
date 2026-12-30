shader_type canvas_item;
render_mode unshaded;

instance uniform float platform_height = 28.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;
instance uniform float energy_phase = 0.0;
instance uniform float charge_signal: hint_range(0.0, 1.0) = 0.0;
instance uniform float energy_band_y = 0.16;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	float value = noise2(p) * 0.5;
	p *= 2.0;
	value += noise2(p) * 0.25;
	p *= 2.0;
	value += noise2(p) * 0.125;
	return value / 0.875;
}

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);
	float time = TIME;
	float phase = time * 0.31 + energy_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// Broad low-frequency movement gives the body organic life without
	// turning it into marble or noisy texture.
	vec2 p = vec2(x * 3.4, y * 2.25);
	float warp = fbm2(p * 0.50 + vec2(-phase * 0.07, phase * 0.045));
	vec2 warped = p + vec2((warp - 0.5) * 0.34, (warp - 0.5) * 0.15);
	float broad_cloud = fbm2(warped * vec2(0.64, 0.78)
		+ vec2(-phase * 0.09, phase * 0.04));
	float soft_cloud = fbm2(warped * vec2(1.05, 1.22)
		+ vec2(phase * 0.10, -phase * 0.075));
	float volume = smoothstep(0.27, 0.73, broad_cloud * 0.76 + soft_cloud * 0.24);

	// Rich violet body with a distinct shadow base. The overall level stays
	// controlled; highlights are brighter because the underlying body is darker.
	vec3 idle_shadow = vec3(0.020, 0.005, 0.075);
	vec3 idle_body = vec3(0.145, 0.032, 0.36);
	vec3 idle_energy = vec3(0.72, 0.24, 1.38);
	vec3 active_shadow = vec3(0.006, 0.025, 0.095);
	vec3 active_body = vec3(0.020, 0.145, 0.36);
	vec3 active_energy = vec3(0.16, 0.88, 1.55);
	vec3 shadow_color = mix(idle_shadow, active_shadow, charge);
	vec3 body_color = mix(idle_body, active_body, charge);
	vec3 energy_color = mix(idle_energy, active_energy, charge);

	// Rounded body volume: brighter upper shoulder, deep lower half and
	// gently shaded sides. The shading is deliberately broad and readable.
	float lower_depth = smoothstep(0.12, 0.98, y);
	float side_distance = min(x, 1.0 - x);
	float side_shadow = 1.0 - smoothstep(0.0, 0.16, side_distance);
	vec3 color = mix(body_color * 1.22, shadow_color * 0.64, lower_depth * 0.78);
	color *= 1.0 - side_shadow * 0.30;
	color += energy_color * (0.045 + volume * 0.105);
	color += mix(vec3(0.26, 0.07, 0.66), vec3(0.045, 0.44, 0.96), charge)
		* broad_cloud * 0.060;

	// Definite top bevel reflection: narrow bright crest, broad reflected
	// patch, and a tiny secondary glint for a more playful, polished surface.
	float highlight_center = 0.105 + 0.018 * sin(x * 4.0 - phase * 0.38);
	float crest = exp(-pow((y - highlight_center) / 0.052, 2.0))
		* smoothstep(0.025, 0.15, x)
		* (1.0 - smoothstep(0.82, 0.985, x));
	float broad_gloss = exp(-pow((y - (0.19 + 0.025 * sin(x * 3.7 - phase * 0.3))) / 0.13, 2.0))
		* smoothstep(0.04, 0.23, x)
		* (1.0 - smoothstep(0.70, 0.95, x));
	float gloss_patch = exp(-pow((x - 0.23) / 0.19, 2.0)
		- pow((y - 0.20) / 0.12, 2.0));
	float secondary_glint = exp(-pow((x - 0.79) / 0.10, 2.0)
		- pow((y - 0.30) / 0.075, 2.0));
	vec3 highlight_color = mix(vec3(1.05, 0.74, 1.62), vec3(0.60, 1.24, 1.78), charge);
	color += highlight_color * (crest * 0.38 + broad_gloss * 0.13
		+ gloss_patch * 0.18 + secondary_glint * 0.10);

	// A soft inner energy core and two slow currents make the body feel less
	// like a blank capsule. Their shapes remain broad and gently animated.
	float inner_core = exp(-pow((x - 0.48) / 0.43, 2.0)
		- pow((y - 0.46) / 0.43, 2.0));
	color += energy_color * inner_core * (0.045 + volume * 0.045);
	float current_a = 0.42 + 0.060 * sin(x * 3.7 - phase * 0.46);
	float current_b = 0.68 + 0.045 * sin(x * 2.6 + phase * 0.36 + 1.3);
	float flow_a = exp(-pow((y - current_a) / 0.15, 2.0));
	float flow_b = exp(-pow((y - current_b) / 0.19, 2.0));
	color += energy_color * (flow_a * 0.075 + flow_b * 0.045)
		* (0.78 + 0.22 * broad_cloud);

	// The charge vein is embedded in the body and spreads a controlled bloom
	// into its top surface; the separate edge layer still carries the bilateral front.
	float band_y = energy_band_y + 0.003 * sin(x * 4.8 - phase * 0.40);
	float band_bloom = exp(-pow((y - band_y) / 0.11, 2.0));
	float band_core = exp(-pow((y - band_y) / 0.040, 2.0));
	vec3 vein_color = mix(vec3(0.66, 0.20, 1.34), vec3(0.08, 0.92, 1.60), charge);
	color += vein_color * (band_bloom * 0.20 + band_core * 0.16);

	// Landing light ripples through the material.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.17, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.32, 0.14, 0.80), vec3(0.18, 1.02, 1.58), charge)
		* landing_wave * 0.21;

	// Let the lower body lose definition into the existing resonance aura.
	// The field itself is drawn separately and is intentionally untouched.
	float edge_cloud = fbm2(vec2(
		x * 3.0 + phase * 0.13,
		0.40 + phase * 0.06
	));
	float fade_start = 0.73 + (edge_cloud - 0.5) * 0.10
		+ 0.010 * sin(x * 5.0 + phase * 0.22);
	float fade_end = 0.995 + (edge_cloud - 0.5) * 0.012;
	float bottom_presence = 1.0 - smoothstep(fade_start, fade_end, y);
	float lower_cloud = fbm2(vec2(
		x * 4.5 - phase * 0.16,
		y * 2.7 + phase * 0.12
	));
	float cloud_density = mix(0.80, 1.0, smoothstep(0.26, 0.76, lower_cloud));
	float side_softness = mix(0.86, 1.0, smoothstep(0.0, 0.045, side_distance));
	float top_softness = smoothstep(0.0, 0.010, y);
	float alpha = bottom_presence * cloud_density * side_softness * top_softness * 0.98;

	float bottom_glow = smoothstep(0.64, 0.94, y)
		* (1.0 - smoothstep(0.83, 1.0, lower_cloud));
	color += mix(vec3(0.24, 0.065, 0.68), vec3(0.06, 0.44, 0.98), charge)
		* bottom_glow * 0.065;

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
