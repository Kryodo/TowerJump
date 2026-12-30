shader_type canvas_item;
render_mode unshaded;

instance uniform float platform_height = 32.0;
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
	float phase = time * 0.38 + energy_phase;
	float charge = clamp(charge_signal, 0.0, 1.0);

	// A rounded arcade-energy body: rich, mostly opaque and softly inflated.
	// The shading is intentionally broad and simple, not marbled or icy.
	vec2 p = vec2(x * 3.8, y * 2.7);
	float warp = fbm2(p * 0.52 + vec2(-phase * 0.075, phase * 0.045));
	vec2 warped = p + vec2((warp - 0.5) * 0.42, (warp - 0.5) * 0.18);
	float broad_cloud = fbm2(warped * vec2(0.68, 0.82)
		+ vec2(-phase * 0.10, phase * 0.045));
	float soft_cloud = fbm2(warped * vec2(1.12, 1.34)
		+ vec2(phase * 0.12, -phase * 0.09));
	float volume = smoothstep(0.26, 0.74, broad_cloud * 0.72 + soft_cloud * 0.28);

	vec3 idle_shadow = vec3(0.035, 0.008, 0.12);
	vec3 idle_body = vec3(0.19, 0.045, 0.43);
	vec3 idle_light = vec3(0.78, 0.28, 1.48);
	vec3 active_shadow = vec3(0.008, 0.035, 0.13);
	vec3 active_body = vec3(0.025, 0.18, 0.44);
	vec3 active_light = vec3(0.20, 1.02, 1.72);

	vec3 shadow_color = mix(idle_shadow, active_shadow, charge);
	vec3 body_color = mix(idle_body, active_body, charge);
	vec3 energy_color = mix(idle_light, active_light, charge);

	// A gentle top-to-bottom gradient gives the form volume while keeping
	// the entire body legible against the dark playfield.
	float lower_depth = smoothstep(0.10, 1.0, y);
	vec3 color = mix(body_color * 1.20, shadow_color, lower_depth * 0.48);
	color += energy_color * (0.10 + volume * 0.16);
	color += mix(vec3(0.30, 0.085, 0.72), vec3(0.055, 0.56, 1.08), charge)
		* broad_cloud * 0.11;

	// One broad glossy highlight and a smaller soft glint create a friendly,
	// tactile surface like the orb rather than a hard plastic block.
	float highlight_center = 0.13 + 0.018 * sin(x * 4.4 - phase * 0.42);
	float broad_highlight = exp(-pow((y - highlight_center) / 0.105, 2.0))
		* smoothstep(0.02, 0.18, x)
		* (1.0 - smoothstep(0.80, 0.98, x));
	float highlight_patch = exp(-pow((x - 0.25) / 0.24, 2.0)
		- pow((y - 0.17) / 0.15, 2.0));
	vec3 highlight_color = mix(vec3(1.05, 0.72, 1.60), vec3(0.62, 1.25, 1.72), charge);
	color += highlight_color * (broad_highlight * 0.28 + highlight_patch * 0.15);

	// Two broad, slow energy currents move through the body. They are soft
	// luminous volumes, not thin veins or noisy texture streaks.
	float current_a = 0.42 + 0.075 * sin(x * 4.2 - phase * 0.52);
	float current_b = 0.70 + 0.055 * sin(x * 3.1 + phase * 0.43 + 1.4);
	float flow_a = exp(-pow((y - current_a) / 0.15, 2.0));
	float flow_b = exp(-pow((y - current_b) / 0.18, 2.0));
	float current_strength = 0.74 + 0.26 * broad_cloud;
	color += energy_color * (flow_a * 0.10 + flow_b * 0.07) * current_strength;

	// The bilateral charge strip is embedded in the body by a wider field of
	// matching light, which blends softly into the top surface.
	float band_y = energy_band_y + 0.004 * sin(x * 5.0 - phase * 0.45);
	float band_bloom = exp(-pow((y - band_y) / 0.105, 2.0));
	float band_core = exp(-pow((y - band_y) / 0.035, 2.0));
	vec3 vein_color = mix(vec3(0.76, 0.26, 1.52), vec3(0.12, 1.08, 1.75), charge);
	color += vein_color * (band_bloom * 0.24 + band_core * 0.18);

	// Landing light ripples through the whole surface.
	float landing_wave = exp(-pow((y - landing_pulse) / 0.19, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	color += mix(vec3(0.42, 0.18, 0.92), vec3(0.18, 1.10, 1.72), charge)
		* landing_wave * 0.25;

	// Mostly opaque center with just a little feathering at the perimeter.
	// The outer silhouette comes from the inflated mesh, not a transparency mask.
	float edge_x = min(x, 1.0 - x);
	float edge_y = min(y, 1.0 - y);
	float side_feather = mix(0.86, 1.0, smoothstep(0.0, 0.055, edge_x));
	float vertical_feather = mix(0.88, 1.0, smoothstep(0.0, 0.055, edge_y));
	float alpha = side_feather * vertical_feather * (0.94 + volume * 0.045);

	// Gentle breathing changes illumination rather than making the collision
	// or landing surface drift. This keeps the pad lively but easy to read.
	float breathe = 0.5 + 0.5 * sin(time * 1.05 + energy_phase);
	color += energy_color * (0.018 + breathe * 0.025);

	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
