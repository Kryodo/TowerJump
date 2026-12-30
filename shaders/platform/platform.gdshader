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
	float phase = time * 0.34 + energy_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// Broad low-frequency clouds keep the material alive without the icy,
	// marbled texture of the previous pass.
	vec2 p = vec2(x * 3.5, y * 2.35);
	float warp = fbm2(p * 0.52 + vec2(-phase * 0.075, phase * 0.045));
	vec2 warped = p + vec2((warp - 0.5) * 0.38, (warp - 0.5) * 0.16);
	float broad_cloud = fbm2(warped * vec2(0.66, 0.80)
		+ vec2(-phase * 0.095, phase * 0.04));
	float soft_cloud = fbm2(warped * vec2(1.08, 1.28)
		+ vec2(phase * 0.11, -phase * 0.08));
	float volume = smoothstep(0.28, 0.72, broad_cloud * 0.76 + soft_cloud * 0.24);

	// Darker body colors leave room for highlights to read as separate light.
	vec3 idle_shadow = vec3(0.018, 0.004, 0.065);
	vec3 idle_body = vec3(0.105, 0.024, 0.27);
	vec3 idle_energy = vec3(0.56, 0.18, 1.10);
	vec3 active_shadow = vec3(0.006, 0.022, 0.085);
	vec3 active_body = vec3(0.015, 0.115, 0.30);
	vec3 active_energy = vec3(0.13, 0.76, 1.34);
	vec3 shadow_color = mix(idle_shadow, active_shadow, charge);
	vec3 body_color = mix(idle_body, active_body, charge);
	vec3 energy_color = mix(idle_energy, active_energy, charge);

	// A clear upper-to-lower light gradient gives the form depth and weight.
	float lower_depth = smoothstep(0.08, 0.98, y);
	vec3 color = mix(body_color * 1.05, shadow_color * 0.72, lower_depth * 0.78);
	color += energy_color * (0.045 + volume * 0.105);
	color += mix(vec3(0.24, 0.065, 0.58), vec3(0.045, 0.42, 0.88), charge)
		* broad_cloud * 0.055;

	// Separate glossy reflection: narrower and brighter than the underlying
	// body, with a second broad patch that gives it a playful gel finish.
	float highlight_center = 0.125 + 0.014 * sin(x * 4.2 - phase * 0.38);
	float broad_highlight = exp(-pow((y - highlight_center) / 0.068, 2.0))
		* smoothstep(0.025, 0.18, x)
		* (1.0 - smoothstep(0.80, 0.98, x));
	float highlight_patch = exp(-pow((x - 0.24) / 0.21, 2.0)
		- pow((y - 0.165) / 0.105, 2.0));
	vec3 highlight_color = mix(vec3(0.88, 0.62, 1.42), vec3(0.52, 1.05, 1.55), charge);
	color += highlight_color * (broad_highlight * 0.34 + highlight_patch * 0.18);

	// Two broad currents travel through the interior. Their shading is more
	// restrained than the highlight, so the body keeps distinct light layers.
	float current_a = 0.39 + 0.060 * sin(x * 3.9 - phase * 0.48);
	float current_b = 0.68 + 0.045 * sin(x * 2.8 + phase * 0.40 + 1.4);
	float flow_a = exp(-pow((y - current_a) / 0.16, 2.0));
	float flow_b = exp(-pow((y - current_b) / 0.19, 2.0));
	float current_strength = 0.72 + 0.28 * broad_cloud;
	color += energy_color * (flow_a * 0.065 + flow_b * 0.045) * current_strength;

	// The charge vein stays embedded, with a soft bloom that bleeds into the top.
	float band_y = energy_band_y + 0.003 * sin(x * 4.8 - phase * 0.40);
	float band_bloom = exp(-pow((y - band_y) / 0.095, 2.0));
	float band_core = exp(-pow((y - band_y) / 0.032, 2.0));
	vec3 vein_color = mix(vec3(0.62, 0.19, 1.28), vec3(0.08, 0.86, 1.48), charge);
	color += vein_color * (band_bloom * 0.18 + band_core * 0.14);

	// Landing light ripples through the body as a soft, short-lived wave.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.17, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.30, 0.13, 0.72), vec3(0.16, 0.94, 1.42), charge)
		* landing_wave * 0.20;

	// The upper and middle body stay solid. The final third dissolves through
	// a broad noisy cloud boundary, so no hard lower edge remains visible.
	float edge_cloud = fbm2(vec2(
		x * 3.4 + phase * 0.16,
		0.42 + phase * 0.07
	));
	float fade_start = 0.69 + (edge_cloud - 0.5) * 0.12
		+ 0.012 * sin(x * 5.2 + phase * 0.24);
	float fade_end = 0.99 + (edge_cloud - 0.5) * 0.018;
	float bottom_presence = 1.0 - smoothstep(fade_start, fade_end, y);

	// The last trace breaks into wide, soft density pockets, never sharp shards.
	float lower_cloud = fbm2(vec2(
		x * 5.2 - phase * 0.18,
		y * 3.2 + phase * 0.14
	));
	float cloud_density = mix(0.68, 1.0, smoothstep(0.24, 0.78, lower_cloud));
	float side_distance = min(x, 1.0 - x);
	float side_softness = mix(0.88, 1.0, smoothstep(0.0, 0.045, side_distance));
	float top_softness = smoothstep(0.0, 0.012, y);
	float alpha = bottom_presence * cloud_density * side_softness * top_softness * 0.98;

	// Faint color continues through the dissolving lower volume into the soft
	// resonance atmosphere underneath.
	float lower_glow = smoothstep(0.61, 0.94, y)
		* (1.0 - smoothstep(0.82, 1.0, lower_cloud));
	color += mix(vec3(0.22, 0.055, 0.60), vec3(0.055, 0.38, 0.82), charge)
		* lower_glow * 0.075;

	// A little breathing in the surface illumination adds life without
	// deforming the landing plane or changing the collision shape.
	float breathe = 0.5 + 0.5 * sin(time * 1.05 + energy_phase);
	color += energy_color * (0.010 + breathe * 0.018);

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
