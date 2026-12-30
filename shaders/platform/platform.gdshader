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
	float phase = TIME * 0.30 + energy_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// A coherent, rounded platform body: rich violet enamel with soft internal
	// energy. The silhouette stays conventional; the quality comes from light.
	vec2 field = vec2(x * 3.2, y * 2.1);
	float cloud_a = fbm2(field * 0.72 + vec2(-phase * 0.10, phase * 0.055));
	float cloud_b = fbm2(field * 1.35 + vec2(phase * 0.13, -phase * 0.085));
	float cloud = smoothstep(0.26, 0.76, cloud_a * 0.68 + cloud_b * 0.32);

	vec3 idle_top = vec3(0.125, 0.032, 0.285);
	vec3 idle_mid = vec3(0.075, 0.016, 0.19);
	vec3 idle_low = vec3(0.024, 0.006, 0.075);
	vec3 active_top = vec3(0.025, 0.16, 0.37);
	vec3 active_mid = vec3(0.012, 0.085, 0.24);
	vec3 active_low = vec3(0.004, 0.028, 0.10);

	vec3 top_color = mix(idle_top, active_top, charge);
	vec3 mid_color = mix(idle_mid, active_mid, charge);
	vec3 low_color = mix(idle_low, active_low, charge);
	float lower_shade = smoothstep(0.26, 1.0, y);
	vec3 color = mix(top_color, mid_color, smoothstep(0.02, 0.52, y));
	color = mix(color, low_color, lower_shade * 0.82);

	// Rounded side shading gives the body a soft inflated profile without
	// drawing a hard outline around it.
	float side_distance = min(x, 1.0 - x);
	float side_shadow = 1.0 - smoothstep(0.0, 0.13, side_distance);
	color *= 1.0 - side_shadow * 0.32;
	color += mix(vec3(0.28, 0.085, 0.70), vec3(0.055, 0.44, 0.98), charge)
		* (cloud - 0.30) * 0.11;
	color += mix(vec3(0.43, 0.16, 0.92), vec3(0.08, 0.65, 1.18), charge)
		* cloud * (0.035 + 0.025 * (1.0 - lower_shade));

	// Main glossy reflection: a narrow bright crest with a much broader,
	// softer reflection underneath. These are intentionally distinct layers.
	float crest_y = 0.115 + 0.018 * sin(x * 4.3 - phase * 0.34);
	float top_crest = exp(-pow((y - crest_y) / 0.048, 2.0))
		* smoothstep(0.025, 0.14, x)
		* (1.0 - smoothstep(0.84, 0.985, x));
	float broad_reflection = exp(-pow((y - (0.255 + 0.025 * sin(x * 3.0 - phase * 0.25))) / 0.145, 2.0))
		* smoothstep(0.05, 0.24, x)
		* (1.0 - smoothstep(0.72, 0.96, x));
	float soft_glint = exp(-pow((x - 0.22) / 0.16, 2.0)
		- pow((y - 0.20) / 0.105, 2.0));
	vec3 gloss_color = mix(vec3(1.05, 0.72, 1.55), vec3(0.58, 1.20, 1.72), charge);
	color += gloss_color * (top_crest * 0.42 + broad_reflection * 0.14 + soft_glint * 0.15);

	// Two slow, wide currents add life without turning the material into marble.
	float current_a = 0.48 + 0.055 * sin(x * 4.0 - phase * 0.42);
	float current_b = 0.72 + 0.040 * sin(x * 3.0 + phase * 0.36 + 1.4);
	float flow_a = exp(-pow((y - current_a) / 0.15, 2.0));
	float flow_b = exp(-pow((y - current_b) / 0.18, 2.0));
	color += mix(vec3(0.38, 0.11, 0.88), vec3(0.08, 0.62, 1.22), charge)
		* (flow_a * 0.055 + flow_b * 0.035) * (0.78 + cloud * 0.22);

	// The embedded energy groove receives the same violet-to-cyan light as
	// the animated bilateral edge above it.
	float band_y = energy_band_y + 0.0025 * sin(x * 5.0 - phase * 0.42);
	float band_bloom = exp(-pow((y - band_y) / 0.11, 2.0));
	vec3 band_color = mix(vec3(0.52, 0.15, 1.20), vec3(0.08, 0.85, 1.55), charge);
	color += band_color * band_bloom * 0.12;

	// Landing response moves through the body rather than stopping at the strip.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.17, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.32, 0.13, 0.82), vec3(0.15, 0.96, 1.55), charge)
		* landing_wave * 0.20;

	// The very bottom loses opacity over a shallow, softly irregular boundary,
	// allowing the preserved resonance field to merge with the platform.
	float bottom_noise = fbm2(vec2(x * 3.0 + phase * 0.13, 0.42 + phase * 0.06));
	float fade_start = 0.87 + (bottom_noise - 0.5) * 0.035;
	float bottom_fade = 1.0 - smoothstep(fade_start, 1.015, y);
	float alpha = bottom_fade * mix(0.94, 1.0, cloud);

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
