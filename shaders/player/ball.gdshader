shader_type canvas_item;

// Toon arcade energy orb.
// A rounded, opaque enamel-like energy body with a strong cel-lit shell,
// broad living energy swirls and a linked trail emission.
// The original circular mask and all gameplay response uniforms are preserved.

uniform int palette_mode = 1;
uniform float rim_breath = 1.0;
uniform float landing_anticipation = 0.0;
uniform float landing_confirmation = 0.0;
uniform float combo_energy = 0.0;
uniform vec3 combo_tint = vec3(0.24, 1.02, 1.42);
uniform int combo_core_quality = 0;
uniform float combo_core_blend = 0.0;
uniform float combo_core_active = 0.0;
uniform float combo_activation_flash = 0.0;
uniform float streak_activation_flash = 0.0;
uniform vec2 trail_direction = vec2(0.0, 1.0);
uniform float trail_emission_strength = 0.0;
uniform vec3 trail_emission_color = vec3(1.02, 0.50, 1.48);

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
	return value;
}

void fragment() {
	float time = TIME;
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	vec2 sample_uv = clamp(p * 0.5 + 0.5, vec2(0.0), vec2(1.0));
	float mask = texture(TEXTURE, sample_uv).a;
	float sphere_depth = sqrt(max(1.0 - d * d, 0.0));

	vec3 normal = normalize(vec3(p, sphere_depth));
	vec3 light_direction = normalize(vec3(-0.46, -0.62, 0.64));
	float diffuse = max(dot(normal, light_direction), 0.0);

	float landing_charge = clamp(landing_anticipation, 0.0, 1.0);
	float landing_flash = clamp(landing_confirmation, 0.0, 1.0);
	float combo_blend = clamp(combo_core_blend, 0.0, 1.0);
	float combo_hit = clamp(combo_activation_flash, 0.0, 1.0);
	float streak_hit = clamp(streak_activation_flash, 0.0, 1.0);

	vec3 shell_shadow;
	vec3 shell_base;
	vec3 shell_mid;
	vec3 shell_light;
	vec3 shell_gloss;
	vec3 current_cyan;
	vec3 current_pink;
	vec3 current_lavender;
	vec3 core_color;
	vec3 outer_core_color;
	vec3 rim_color;
	vec3 ink_color;

	if (palette_mode == 1) {
		// Rich violet enamel: broad, readable colour planes rather than HDR glow.
		// Clay-like violet enamel, calibrated against the platform's purple body.
		shell_shadow = vec3(0.022, 0.010, 0.048);
		shell_base = vec3(0.078, 0.036, 0.158);
		shell_mid = vec3(0.215, 0.112, 0.335);
		shell_light = vec3(0.385, 0.235, 0.535);
		shell_gloss = vec3(0.72, 0.58, 0.88);
		// The spiral keeps its cyan/pink/lavender identity as pigment inlays.
		current_cyan = vec3(0.12, 0.39, 0.60);
		current_pink = vec3(0.68, 0.20, 0.54);
		current_lavender = vec3(0.48, 0.32, 0.72);
		core_color = vec3(0.62, 0.46, 0.82);
		outer_core_color = vec3(0.16, 0.065, 0.29);
		rim_color = vec3(0.30, 0.15, 0.52);
		ink_color = vec3(0.025, 0.006, 0.085);
	} else {
		shell_shadow = vec3(0.008, 0.035, 0.12);
		shell_base = vec3(0.025, 0.16, 0.41);
		shell_mid = vec3(0.065, 0.34, 0.69);
		shell_light = vec3(0.17, 0.58, 0.92);
		shell_gloss = vec3(0.68, 1.02, 1.38);
		current_cyan = vec3(0.14, 0.76, 1.12);
		current_pink = vec3(0.30, 0.52, 1.08);
		current_lavender = vec3(0.43, 0.68, 1.12);
		core_color = vec3(0.82, 1.20, 1.58);
		outer_core_color = vec3(0.045, 0.58, 1.12);
		rim_color = vec3(0.18, 0.68, 1.12);
		ink_color = vec3(0.004, 0.025, 0.085);
	}

	// Three broad toon-light bands give the body a friendly illustrated volume.
	// Wider, clearer toon bands make the shell read as a solid coloured object.
	// Broad, clean toon bands: deep underside, solid body, upper-left lit plane.
	float shade_1 = smoothstep(0.045, 0.19, diffuse);
	float shade_2 = smoothstep(0.37, 0.50, diffuse);
	float shade_3 = smoothstep(0.70, 0.84, diffuse);
	vec3 color = mix(shell_shadow, shell_base, shade_1 * 0.98);
	color = mix(color, shell_mid, shade_2 * 0.90);
	color = mix(color, shell_light, shade_3 * 0.74);

	// A dark coloured edge gives the mascot a readable illustrated silhouette.
	float ink_rim = smoothstep(0.78, 0.96, d);
	color = mix(color, ink_color, ink_rim * 0.24);
	float rim_band = exp(-pow((d - 0.865) / 0.075, 2.0));
	color += rim_color * rim_band * (0.028 + rim_breath * 0.008);

	// Oversized playful enamel highlights: one broad soft patch and two crisp
	// glints, deliberately more graphic than a realistic glass reflection.
	// A broad, soft-edged painted highlight replaces the glassy multi-glint look.
	// One broad painted highlight and a restrained short glint, not glass streaks.
	float gloss_patch_distance = length((p - vec2(-0.34, -0.39)) / vec2(0.50, 0.34));
	float gloss_patch = 1.0 - smoothstep(0.52, 1.0, gloss_patch_distance);
	float gloss_dash = exp(-pow((p.y + 0.66 + p.x * 0.12) / 0.064, 2.0))
		* smoothstep(-0.82, -0.54, p.x)
		* (1.0 - smoothstep(-0.12, 0.18, p.x));
	color += shell_gloss * gloss_patch * 0.27;
	color += shell_gloss * gloss_dash * 0.095;

	// Two broad spiral currents move through the body like colourful liquid
	// ribbons. Their shapes are deliberately chunky and easy to read.
	float cloud_a = fbm2(p * 3.0 + vec2(time * 0.10, -time * 0.08));
	float cloud_b = fbm2(p * 5.0 + vec2(-time * 0.08, time * 0.11));
	float warp = (cloud_a - 0.48) * 0.72 + (cloud_b - 0.5) * 0.34;
	float angle = atan(p.y, p.x);
	float spiral_phase = angle * 2.0 - d * 7.6 + time * 0.62 + warp;
	float spiral_a = 0.5 + 0.5 * sin(spiral_phase);
	float spiral_b = 0.5 + 0.5 * sin(spiral_phase - 2.35 + cloud_b * 0.48);
	float current_a = 1.0 - smoothstep(0.16, 0.35, abs(spiral_a - 0.76));
	float current_b = 1.0 - smoothstep(0.20, 0.39, abs(spiral_b - 0.72));
	float interior = 1.0 - smoothstep(0.54, 0.94, d);
	current_a *= interior;
	current_b *= interior;

	vec3 current_color_a = mix(current_pink, current_lavender, 0.52 + 0.18 * sin(time * 0.7 + d * 4.0));
	vec3 current_color_b = mix(current_cyan, current_lavender, 0.35 + 0.20 * sin(time * 0.8 - d * 3.0));
	// Keep the swirls broad and saturated, but integrate them into the enamel
	// instead of letting them behave like emissive light ribbons.
	// The swirls are coloured inlays inside the opaque shell, not glowing ribbons.
	color = mix(color, current_color_a, current_a * 0.32);
	color = mix(color, current_color_b, current_b * 0.27);
	color += current_color_a * current_a * 0.006;
	color += current_color_b * current_b * 0.005;

	// Fine luminous borders make the currents feel painted into a 3D shell.
	float current_edge_a = exp(-pow((abs(spiral_a - 0.76) - 0.18) / 0.035, 2.0)) * interior;
	float current_edge_b = exp(-pow((abs(spiral_b - 0.72) - 0.20) / 0.040, 2.0)) * interior;
	// A subtle darker bevel along the inlay borders seats the pattern in the shell.
	float current_bevel_a = exp(-pow((abs(spiral_a - 0.76) - 0.225) / 0.052, 2.0)) * interior;
	float current_bevel_b = exp(-pow((abs(spiral_b - 0.72) - 0.245) / 0.058, 2.0)) * interior;
	color = mix(color, shell_shadow, current_bevel_a * 0.14);
	color = mix(color, shell_shadow, current_bevel_b * 0.12);
	color += shell_gloss * current_edge_a * 0.010;
	color += shell_gloss * current_edge_b * 0.009;

	// The core is a bright, friendly energy nucleus, layered into the body.
	float core_pulse = 0.5 + 0.5 * sin(time * 1.75);
	float core_radius = mix(0.215, 0.245, core_pulse)
		* (1.0 + combo_blend * 0.08 + landing_charge * 0.14
		+ combo_hit * 0.10 + streak_hit * 0.06);
	float core_glow = exp(-pow(d / (core_radius * 1.95), 2.0));
	float core_fill = exp(-pow(d / (core_radius * 1.18), 2.0));
	float core_hot = exp(-pow(d / (core_radius * 0.55), 2.0));

	vec3 quality_color;
	if (combo_core_quality == 2) {
		quality_color = vec3(3.6, 4.2, 4.7);
	} else if (combo_core_quality == 1) {
		quality_color = vec3(2.4, 0.48, 5.2);
	} else {
		quality_color = vec3(0.12, 1.55, 2.95);
	}
	vec3 live_core_color = mix(core_color, quality_color, combo_blend);
	live_core_color = mix(live_core_color, vec3(5.0, 4.7, 6.2), landing_flash * 0.58);
	live_core_color = mix(live_core_color, vec3(5.0, 2.25, 0.28), streak_hit * 0.68);
	color += outer_core_color * core_glow * (0.028 + landing_charge * 0.055 + combo_hit * 0.13);
	color = mix(color, live_core_color, core_fill * 0.30);
	color += live_core_color * core_hot * 0.032;

	// The rear of the mascot still emits the trail from one shared, directional
	// energy source, now coloured to match the brighter toon palette.
	vec2 emission_direction = normalize(trail_direction);
	vec2 radial_direction = p / max(d, 0.001);
	float emission_alignment = dot(radial_direction, emission_direction);
	float emission_edge_gate = smoothstep(0.40, 0.76, d);
	float emission_hotspot = exp(-pow((1.0 - emission_alignment) / 0.24, 2.0)) * emission_edge_gate;
	float emission_axis = dot(p, emission_direction);
	float emission_cross_axis = abs(p.x * emission_direction.y - p.y * emission_direction.x);
	float emission_stream = exp(-pow(emission_cross_axis / 0.34, 2.0))
		* smoothstep(-0.16, 0.62, emission_axis)
		* (0.62 + 0.38 * sphere_depth);
	float emission_strength = clamp(trail_emission_strength, 0.0, 1.0);
	float linked_emission = (emission_stream * 0.54 + emission_hotspot * 0.96) * emission_strength;
	color = mix(color, trail_emission_color, clamp(linked_emission * 0.13, 0.0, 0.22));
	color += trail_emission_color * emission_stream * emission_strength * 0.045;
	color += trail_emission_color * emission_hotspot * emission_strength * 0.14;

	// Existing combo, landing and streak feedback stays layered over the mascot.
	color += combo_tint * rim_band * combo_energy * 0.03;
	color += vec3(5.0, 2.25, 0.28) * core_glow * streak_hit * 0.08;
	color += vec3(1.5, 1.7, 2.0) * core_glow * combo_hit * 0.08;

	COLOR = vec4(color, mask);
}
