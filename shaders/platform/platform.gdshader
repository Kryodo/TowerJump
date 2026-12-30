shader_type canvas_item;
render_mode unshaded;

instance uniform float platform_height = 34.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;
instance uniform float dissolve_phase = 0.0;
instance uniform float charge_signal: hint_range(0.0, 1.0) = 0.0;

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
	p *= 2.03;
	value += noise2(p) * 0.25;
	p *= 2.01;
	value += noise2(p) * 0.125;
	return value / 0.875;
}

// A deliberately authored energy lobe. Each form stays broad and connected
// near the body, then gently narrows into a soft rounded tip. The slow sway
// gives the silhouette personality without particle-like randomness.
float energy_lobe(
	float x,
	float y,
	float center_x,
	float start_y,
	float end_y,
	float base_width,
	float seed,
	float time
) {
	float span = max(end_y - start_y, 0.001);
	float t = clamp((y - start_y) / span, 0.0, 1.0);
	float sway = sin(time * 0.68 + seed + t * 2.0) * 0.010
		+ sin(time * 0.39 + seed * 1.7) * 0.006;
	float taper = mix(1.0, 0.34, smoothstep(0.10, 0.94, t));
	float width = base_width * taper;
	float side = 1.0 - smoothstep(width * 0.72, width * 1.08,
		abs(x - center_x - sway));
	float start = smoothstep(start_y - 0.055, start_y + 0.025, y);
	float tip = 1.0 - smoothstep(end_y - 0.115, end_y + 0.012, y);
	return side * start * tip;
}

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);
	float time = TIME;
	float phase = time * 0.38 + dissolve_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// Broad interior currents provide the same soft, living material language
	// as the orb and ribbon. Noise stays inside the body; it does not shred
	// the outer silhouette into random specks.
	vec2 body_uv = vec2(x * 4.8, y * 3.0);
	float warp_a = fbm2(body_uv * 0.68 + vec2(phase * 0.10, -phase * 0.07));
	float warp_b = fbm2(body_uv * 0.84 + vec2(-phase * 0.08, phase * 0.06));
	vec2 warped = body_uv + (vec2(warp_a, warp_b) - 0.5) * 0.72;

	float cloud_a = fbm2(warped * vec2(0.82, 0.92) + vec2(-phase * 0.11, phase * 0.045));
	float cloud_b = fbm2(warped * vec2(1.62, 1.78) + vec2(phase * 0.15, -phase * 0.11));
	float cloud_c = fbm2(warped * vec2(2.7, 3.0) + vec2(-phase * 0.22, phase * 0.17));
	float cloud_volume = smoothstep(0.25, 0.77,
		cloud_a * 0.54 + cloud_b * 0.32 + cloud_c * 0.14);

	vec3 idle_deep = vec3(0.018, 0.006, 0.070);
	vec3 idle_shell = vec3(0.105, 0.035, 0.255);
	vec3 idle_light = vec3(0.88, 0.34, 1.62);
	vec3 active_deep = vec3(0.006, 0.035, 0.105);
	vec3 active_shell = vec3(0.018, 0.145, 0.36);
	vec3 active_light = vec3(0.18, 0.98, 1.68);

	vec3 deep_color = mix(idle_deep, active_deep, charge);
	vec3 shell_color = mix(idle_shell, active_shell, charge);
	vec3 energy_color = mix(idle_light, active_light, charge);
	float upper_volume = 1.0 - smoothstep(0.30, 0.68, y);
	float inner_glow = exp(-pow((y - 0.34) / 0.48, 2.0));

	vec3 color = mix(deep_color, shell_color, 0.48 + cloud_volume * 0.28);
	color += energy_color * cloud_volume * (0.10 + upper_volume * 0.15);
	color += mix(vec3(0.32, 0.105, 0.72), vec3(0.07, 0.62, 1.12), charge)
		* inner_glow * (0.12 + cloud_a * 0.11);

	// Soft, broad highlights make the top read as a glossy energy surface,
	// not as a manufactured bevel or a precisely outlined slab.
	float gloss_curve = y - (0.115 + 0.028 * sin(x * 5.7 - phase * 0.46));
	float gloss_arc = exp(-pow(gloss_curve / 0.105, 2.0))
		* smoothstep(0.035, 0.20, x)
		* (1.0 - smoothstep(0.76, 0.97, x));
	float gloss_patch = exp(-pow((x - 0.24) / 0.25, 2.0)
		- pow((y - 0.15) / 0.14, 2.0));
	color += mix(vec3(0.86, 0.62, 1.34), vec3(0.54, 1.20, 1.70), charge)
		* (gloss_arc * 0.16 + gloss_patch * 0.15);

	// Slowly flowing energy ribbons are visible beneath the glossy surface.
	float current_field = fbm2(vec2(
		x * 3.8 - phase * 0.28 + cloud_a * 0.42,
		y * 2.35 + phase * 0.17
	));
	float soft_current = smoothstep(0.49, 0.82, current_field)
		* (0.30 + cloud_volume * 0.70);
	color += energy_color * soft_current * (0.11 + upper_volume * 0.10);
	float surface_bloom = exp(-pow((y - 0.035) / 0.17, 2.0))
		* (0.62 + cloud_volume * 0.38);
	color += energy_color * surface_bloom * 0.12;

	// Landing ripples travel through the material itself.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.18, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.28, 0.14, 0.78), vec3(0.24, 1.05, 1.55), charge)
		* landing_wave * 0.24;

	// Silhouette: keep a substantial, continuous body directly under the
	// charge strip. Below it, use four readable, stylized lobes rather than
	// high-frequency noise, shredded edges or a uniform alpha fade.
	float continuous_body = 1.0 - smoothstep(0.465, 0.535, y);
	float lobe_a = energy_lobe(x, y, 0.145, 0.475, 0.90, 0.132, 0.7, time);
	float lobe_b = energy_lobe(x, y, 0.385, 0.485, 0.80, 0.115, 2.1, time);
	float lobe_c = energy_lobe(x, y, 0.635, 0.475, 0.96, 0.137, 3.8, time);
	float lobe_d = energy_lobe(x, y, 0.865, 0.49, 0.86, 0.122, 5.2, time);
	float lower_forms = max(max(lobe_a, lobe_b), max(lobe_c, lobe_d));
	float alpha = max(continuous_body, lower_forms);

	// Soft light pools inside each lobe, emphasizing rounded forms rather
	// than adding random particles. Their movement follows the lobe sway.
	float lobe_glow = max(max(lobe_a, lobe_b), max(lobe_c, lobe_d));
	vec3 lobe_tint = mix(vec3(0.64, 0.25, 1.42), vec3(0.18, 0.90, 1.54), charge);
	color += lobe_tint * lobe_glow * (0.16 + cloud_volume * 0.10);

	// A delicate atmospheric transition softens only the very ends of the
	// lobes into space. It is not a continuous outline around the platform.
	float tip_haze = exp(-pow((y - 0.82) / 0.22, 2.0)) * lower_forms;
	color += lobe_tint * tip_haze * 0.055;

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
