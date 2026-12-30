shader_type canvas_item;
render_mode unshaded;

instance uniform float platform_height = 38.0;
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
	float phase = time * 0.42 + energy_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// Broad, slow cloud currents give the cushion a soft living volume.
	// Noise is stretched horizontally and warped gently; the body never
	// breaks into hard fragments or high-frequency surface noise.
	vec2 body_uv = vec2(x * 4.5, y * 2.7);
	float warp_a = fbm2(body_uv * 0.64 + vec2(phase * 0.09, -phase * 0.06));
	float warp_b = fbm2(body_uv * 0.78 + vec2(-phase * 0.07, phase * 0.055));
	vec2 warped = body_uv + (vec2(warp_a, warp_b) - 0.5) * 0.68;

	float cloud_a = fbm2(warped * vec2(0.76, 0.82) + vec2(-phase * 0.105, phase * 0.04));
	float cloud_b = fbm2(warped * vec2(1.42, 1.58) + vec2(phase * 0.13, -phase * 0.095));
	float cloud_c = fbm2(warped * vec2(2.42, 2.75) + vec2(-phase * 0.20, phase * 0.15));
	float cloud_volume = smoothstep(0.24, 0.76,
		cloud_a * 0.56 + cloud_b * 0.31 + cloud_c * 0.13);

	vec3 idle_deep = vec3(0.022, 0.008, 0.082);
	vec3 idle_shell = vec3(0.13, 0.045, 0.31);
	vec3 idle_light = vec3(0.96, 0.43, 1.76);
	vec3 active_deep = vec3(0.007, 0.035, 0.11);
	vec3 active_shell = vec3(0.018, 0.16, 0.39);
	vec3 active_light = vec3(0.20, 1.08, 1.82);

	vec3 deep_color = mix(idle_deep, active_deep, charge);
	vec3 shell_color = mix(idle_shell, active_shell, charge);
	vec3 energy_color = mix(idle_light, active_light, charge);
	float top_volume = 1.0 - smoothstep(0.24, 0.68, y);
	float center_volume = exp(-pow((y - 0.43) / 0.50, 2.0));
	float breathe = 0.5 + 0.5 * sin(time * 1.18 + energy_phase);

	vec3 color = mix(deep_color, shell_color, 0.54 + cloud_volume * 0.25);
	color += energy_color * cloud_volume * (0.10 + top_volume * 0.12);
	color += mix(vec3(0.32, 0.11, 0.75), vec3(0.075, 0.62, 1.18), charge)
		* center_volume * (0.10 + cloud_a * 0.08);
	color += energy_color * (0.018 + breathe * 0.018);

	// The top catches a broad, glossy reflection like the orb's soft shell.
	// It is curved and diffused rather than a hard highlight line.
	float gloss_curve = y - (0.14 + 0.026 * sin(x * 5.4 - phase * 0.42));
	float gloss_arc = exp(-pow(gloss_curve / 0.105, 2.0))
		* smoothstep(0.035, 0.22, x)
		* (1.0 - smoothstep(0.76, 0.97, x));
	float gloss_patch = exp(-pow((x - 0.23) / 0.25, 2.0)
		- pow((y - 0.17) / 0.15, 2.0));
	vec3 gloss_color = mix(vec3(0.88, 0.66, 1.42), vec3(0.58, 1.24, 1.76), charge);
	color += gloss_color * (gloss_arc * 0.18 + gloss_patch * 0.16);

	// Slow, wide internal currents drift through the cushion and gently
	// brighten as the ball approaches or activates the platform.
	float current_field = fbm2(vec2(
		x * 3.25 - phase * 0.24 + cloud_a * 0.40,
		y * 2.05 + phase * 0.15
	));
	float current_band = smoothstep(0.47, 0.79, current_field)
		* (0.26 + cloud_volume * 0.74);
	color += energy_color * current_band * (0.10 + top_volume * 0.08);

	// The narrow charge strip is visually embedded in the cushion. This
	// diffuse bloom continues its violet/cyan energy into the body beneath it.
	float band_delta = y - (energy_band_y + 0.008 * sin(x * 5.8 - phase * 0.55));
	float band_bloom = exp(-pow(band_delta / 0.080, 2.0));
	float band_core = exp(-pow(band_delta / 0.027, 2.0));
	vec3 band_color = mix(vec3(0.72, 0.22, 1.42), vec3(0.10, 0.96, 1.72), charge);
	color += band_color * band_bloom * (0.10 + cloud_volume * 0.06);
	color += band_color * band_core * 0.11;

	// Landing energy ripples through the material itself, rather than only
	// flashing the thin strip on the top.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.17, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.30, 0.15, 0.78), vec3(0.22, 1.08, 1.60), charge)
		* landing_wave * 0.22;

	// A single gentle, continuous underside contour. The body remains present
	// almost to its bottom; only its final soft edge melts into the atmosphere.
	// Low-frequency curvature gives it a liquid character without teeth,
	// separate lobes, or random fraying.
	float underside_noise = fbm2(vec2(
		x * 2.4 + phase * 0.12,
		0.35 + phase * 0.08
	));
	float underside_contour = 0.925
		+ 0.014 * sin(x * 7.4 - phase * 0.30)
		+ 0.007 * sin(x * 12.1 + phase * 0.22)
		+ (underside_noise - 0.5) * 0.018;
	float underside_alpha = 1.0 - smoothstep(
		underside_contour - 0.018,
		underside_contour + 0.052,
		y
	);

	// Very restrained side softness keeps the cushion from reading as a
	// perfectly outlined geometric slab, while the top remains easy to land on.
	float side_distance = min(x, 1.0 - x);
	float side_softness = smoothstep(0.0, 0.018, side_distance);
	float top_softness = smoothstep(0.0, 0.010, y);
	float alpha = underside_alpha * side_softness * top_softness;

	// The lower volume catches a few translucent flowing currents. They stay
	// inside the continuous body and lead the eye into the existing soft
	// resonance atmosphere beneath the platform.
	float lower_zone = smoothstep(0.61, 0.80, y)
		* (1.0 - smoothstep(0.88, 0.98, y));
	float lower_current = fbm2(vec2(
		x * 3.0 - phase * 0.22 + cloud_b * 0.38,
		y * 2.6 + phase * 0.19
	));
	float lower_flow = smoothstep(0.53, 0.80, lower_current) * lower_zone;
	color += energy_color * lower_flow * 0.13;

	// A soft atmospheric tint lives just beneath the curved underside.
	float underside_haze = exp(-pow((y - underside_contour - 0.035) / 0.085, 2.0));
	color += mix(vec3(0.32, 0.10, 0.78), vec3(0.08, 0.52, 1.02), charge)
		* underside_haze * 0.045;

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
