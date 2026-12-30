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
	p *= 2.02;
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
	float phase = time * 0.34 + energy_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// A translucent energy membrane: less solid mass, more light suspended
	// inside a soft continuous surface. Broad noise is intentionally restrained
	// so it reads as flowing material rather than cloudy marble or ice.
	vec2 p = vec2(x * 4.0, y * 2.4);
	float warp = fbm2(p * 0.62 + vec2(-phase * 0.10, phase * 0.055));
	vec2 warped = p + vec2((warp - 0.5) * 0.58, (warp - 0.5) * 0.24);
	float broad = fbm2(warped * vec2(0.72, 0.86) + vec2(-phase * 0.12, phase * 0.05));
	float middle = fbm2(warped * vec2(1.28, 1.45) + vec2(phase * 0.16, -phase * 0.12));
	float fine = fbm2(warped * vec2(2.0, 2.35) + vec2(-phase * 0.22, phase * 0.17));
	float volume = smoothstep(0.28, 0.73, broad * 0.60 + middle * 0.30 + fine * 0.10);

	vec3 idle_deep = vec3(0.008, 0.003, 0.038);
	vec3 idle_mid = vec3(0.050, 0.012, 0.145);
	vec3 idle_glow = vec3(0.46, 0.14, 1.10);
	vec3 active_deep = vec3(0.003, 0.025, 0.080);
	vec3 active_mid = vec3(0.010, 0.095, 0.25);
	vec3 active_glow = vec3(0.10, 0.72, 1.38);
	vec3 deep_color = mix(idle_deep, active_deep, charge);
	vec3 mid_color = mix(idle_mid, active_mid, charge);
	vec3 glow_color = mix(idle_glow, active_glow, charge);

	vec3 color = mix(deep_color, mid_color, 0.38 + volume * 0.20);
	color += glow_color * volume * 0.13;
	color += mix(vec3(0.24, 0.07, 0.62), vec3(0.04, 0.42, 0.92), charge)
		* broad * 0.12;

	// Three wide, translucent currents flow diagonally through the membrane.
	// Their soft edges and slow advection echo the ribbon without making
	// narrow technical filaments or a noisy marbled surface.
	float flow_a_center = 0.35 + 0.085 * sin(x * 4.6 - phase * 0.65);
	float flow_b_center = 0.60 + 0.075 * sin(x * 3.7 + phase * 0.48 + 1.7);
	float flow_c_center = 0.80 + 0.045 * sin(x * 5.2 - phase * 0.38 + 2.2);
	float flow_a = exp(-pow((y - flow_a_center) / 0.105, 2.0));
	float flow_b = exp(-pow((y - flow_b_center) / 0.12, 2.0));
	float flow_c = exp(-pow((y - flow_c_center) / 0.08, 2.0));
	float current_noise = 0.72 + 0.28 * middle;
	color += glow_color * (flow_a * 0.12 + flow_b * 0.09 + flow_c * 0.055)
		* current_noise;

	// A broad glossy reflection makes the upper surface feel tactile and
	// slightly cartoon-like, without a hard outline or a metallic bevel.
	float gloss_center = 0.13 + 0.025 * sin(x * 4.7 - phase * 0.42);
	float gloss = exp(-pow((y - gloss_center) / 0.085, 2.0))
		* smoothstep(0.04, 0.19, x)
		* (1.0 - smoothstep(0.78, 0.97, x));
	float gloss_patch = exp(-pow((x - 0.24) / 0.23, 2.0)
		- pow((y - 0.17) / 0.12, 2.0));
	color += mix(vec3(0.78, 0.55, 1.26), vec3(0.52, 1.05, 1.48), charge)
		* (gloss * 0.16 + gloss_patch * 0.14);

	// The charge vein is part of the same membrane. Its glow bleeds inward
	// instead of appearing as an independent raised tube.
	float band_delta = y - (energy_band_y + 0.006 * sin(x * 5.2 - phase * 0.45));
	float band_bloom = exp(-pow(band_delta / 0.105, 2.0));
	float band_core = exp(-pow(band_delta / 0.045, 2.0));
	vec3 vein_color = mix(vec3(0.70, 0.22, 1.30), vec3(0.08, 0.90, 1.55), charge);
	color += vein_color * (band_bloom * 0.20 + band_core * 0.13);

	// Landing ripples travel through the membrane body as a soft wave.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.16, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.30, 0.15, 0.78), vec3(0.18, 0.90, 1.48), charge)
		* landing_wave * 0.20;

	// The silhouette remains continuous and readable. The underside gently
	// dissolves at its final edge, while the top stays stable for landing.
	float lower_softness = 1.0 - smoothstep(0.83, 1.0, y);
	float side_distance = min(x, 1.0 - x);
	float side_softness = smoothstep(0.0, 0.055, side_distance);
	float top_softness = smoothstep(0.0, 0.012, y);
	float base_alpha = mix(0.72, 0.43, smoothstep(0.20, 0.95, y));
	float alpha = base_alpha * lower_softness * side_softness * top_softness;

	// The lower current softens into the surrounding atmosphere rather than
	// ending in a hard drawn line.
	float underside_haze = exp(-pow((y - 0.91) / 0.12, 2.0));
	color += mix(vec3(0.24, 0.07, 0.65), vec3(0.06, 0.43, 0.96), charge)
		* underside_haze * 0.055;

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
