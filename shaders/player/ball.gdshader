shader_type canvas_item;

// Toon-arcade energy orb: rich inlaid colour, broad spherical lighting,
// a deliberate enamel highlight, and a shaded silhouette. The sphere mask,
// swirl motion, and gameplay feedback uniforms remain compatible with ball.tscn.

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
uniform vec3 trail_emission_color = vec3(0.64, 0.28, 0.90);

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

	// A rounded-sphere normal lets all of the colour regions share the same
	// broad light direction, so the swirl feels painted into a solid object.
	vec3 normal = normalize(vec3(p, sphere_depth));
	vec3 light_direction = normalize(vec3(-0.40, -0.46, 0.79));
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
		// Violet is the primary shell; cyan and pink remain distinct inlaid currents.
		shell_shadow = vec3(0.030, 0.006, 0.105);
		shell_base = vec3(0.190, 0.020, 0.420);
		shell_mid = vec3(0.480, 0.075, 0.780);
		shell_light = vec3(0.780, 0.300, 1.120);
		shell_gloss = vec3(1.12, 0.93, 1.30);
		current_cyan = vec3(0.055, 0.78, 1.15);
		current_pink = vec3(1.05, 0.105, 0.62);
		current_lavender = vec3(0.70, 0.40, 1.04);
		core_color = vec3(1.35, 1.12, 1.85);
		outer_core_color = vec3(0.38, 0.10, 0.88);
		rim_color = vec3(0.46, 0.18, 0.82);
		ink_color = vec3(0.012, 0.002, 0.040);
	} else {
		shell_shadow = vec3(0.006, 0.025, 0.095);
		shell_base = vec3(0.018, 0.13, 0.35);
		shell_mid = vec3(0.055, 0.34, 0.69);
		shell_light = vec3(0.18, 0.62, 0.98);
		shell_gloss = vec3(0.70, 1.04, 1.38);
		current_cyan = vec3(0.12, 0.78, 1.16);
		current_pink = vec3(0.34, 0.52, 1.10);
		current_lavender = vec3(0.46, 0.69, 1.15);
		core_color = vec3(0.84, 1.18, 1.60);
		outer_core_color = vec3(0.04, 0.56, 1.12);
		rim_color = vec3(0.18, 0.68, 1.12);
		ink_color = vec3(0.003, 0.018, 0.066);
	}

	// Preserve the established moving swirl: two broad, organic currents with
	// gentle distortion. Their pigment is composited BEFORE the lighting pass.
	float cloud_a = fbm2(p * 3.0 + vec2(time * 0.10, -time * 0.08));
	float cloud_b = fbm2(p * 5.0 + vec2(-time * 0.08, time * 0.11));
	float warp = (cloud_a - 0.48) * 0.72 + (cloud_b - 0.5) * 0.34;
	float angle = atan(p.y, p.x);
	float spiral_phase = angle * 2.0 - d * 7.6 + time * 0.62 + warp;
	float spiral_a = 0.5 + 0.5 * sin(spiral_phase);
	float spiral_b = 0.5 + 0.5 * sin(spiral_phase - 2.35 + cloud_b * 0.48);
	float current_a = 1.0 - smoothstep(0.11, 0.43, abs(spiral_a - 0.76));
	float current_b = 1.0 - smoothstep(0.13, 0.47, abs(spiral_b - 0.72));
	float interior = 1.0 - smoothstep(0.54, 0.98, d);
	current_a *= interior;
	current_b *= interior;

	// Soft bevels make the broad colour currents feel sculpted into the enamel.
	// Their highlight and shadow sides follow the same sphere lighting.
	float current_edge_a = exp(-pow((abs(spiral_a - 0.76) - 0.29) / 0.078, 2.0)) * interior;
	float current_edge_b = exp(-pow((abs(spiral_b - 0.72) - 0.30) / 0.082, 2.0)) * interior;
	float current_bevel = max(current_edge_a, current_edge_b);

	vec3 current_color_a = mix(
		current_pink,
		current_lavender,
		0.36 + 0.16 * sin(time * 0.7 + d * 4.0)
	);
	vec3 current_color_b = mix(
		current_cyan,
		current_lavender,
		0.24 + 0.16 * sin(time * 0.8 - d * 3.0)
	);

	// Build one continuous pigment field from broad violet enamel and the
	// existing pink/cyan/lavender currents. The currents now inherit the sphere's
	// highlights, shadow and contour instead of sitting on top like flat ribbons.
	float body_variation = 0.5 + 0.5 * sin(angle * 1.35 - d * 2.6 + time * 0.16);
	vec3 pigment = mix(shell_base, shell_mid, 0.16 + body_variation * 0.32);
	pigment = mix(pigment, current_color_a, current_a * 0.80);
	pigment = mix(pigment, current_color_b, current_b * 0.76);

	// Broad light-to-shadow transition with a soft illustrated middle plane.
	// Keep the shadow chromatic: deep plum/violet rather than neutral black.
	float shadow_transition = smoothstep(0.02, 0.40, diffuse);
	float lit_transition = smoothstep(0.55, 0.88, diffuse);
	vec3 shadow_pigment = mix(
		shell_shadow,
		pigment * vec3(0.42, 0.30, 0.76),
		0.68
	);
	vec3 color = mix(shadow_pigment, pigment, shadow_transition);
	color = mix(
		color,
		pigment * vec3(1.14, 1.08, 1.28),
		lit_transition * 0.56
	);
	float broad_toon_light = smoothstep(0.55, 0.85, diffuse);
	color += shell_light * broad_toon_light * 0.090;

	float current_bevel_highlight = current_bevel * smoothstep(0.20, 0.70, diffuse);
	float current_bevel_shadow = current_bevel * (1.0 - smoothstep(0.16, 0.48, diffuse));
	color = mix(
		color,
		color * vec3(0.70, 0.58, 0.88),
		current_bevel_shadow * 0.16
	);
	color += shell_gloss * current_bevel_highlight * 0.060;

	// Subtle dark contour near the silhouette, followed by a restrained violet
	// edge response. It frames the orb without turning it into a black outline.
	float edge_contour = smoothstep(0.73, 0.985, d);
	float fresnel = pow(1.0 - clamp(normal.z, 0.0, 1.0), 2.25);
	color = mix(color, ink_color, edge_contour * 0.19);
	color = mix(color, ink_color, fresnel * 0.11);
	float rim_band = exp(-pow((d - 0.885) / 0.072, 2.0));
	color += rim_color * rim_band * (0.050 + rim_breath * 0.014);
	color += rim_color * fresnel * 0.075;

	// A single narrow highlight restores a crisp, readable orb contour.
	float rim_line = exp(-pow((d - 0.925) / 0.032, 2.0));
	float rim_arc = 0.5 + 0.5 * sin(atan(p.y, p.x) * 2.0 + 0.45);
	vec3 rim_tint = mix(
		shell_gloss,
		mix(rim_color, current_cyan, 0.30 + rim_arc * 0.28),
		0.34
	);
	color = mix(color, rim_tint, rim_line * 0.76);

	// A restrained, broad satin sheen keeps the sphere dimensional without
	// the hard candy-like specular dash.
	float gloss_patch_distance = length(
		(p - vec2(-0.34, -0.41)) / vec2(0.68, 0.44)
	);
	float gloss_patch = 1.0 - smoothstep(0.34, 1.04, gloss_patch_distance);
	gloss_patch *= smoothstep(0.12, 0.62, diffuse);
	color = mix(color, shell_gloss, gloss_patch * 0.18);

	vec3 view_direction = vec3(0.0, 0.0, 1.0);
	vec3 reflected_light = reflect(-light_direction, normal);
	float broad_reflection = pow(max(dot(reflected_light, view_direction), 0.0), 18.0);
	float crisp_reflection = pow(max(dot(reflected_light, view_direction), 0.0), 58.0);
	color += shell_gloss * broad_reflection * 0.16;
	color += vec3(1.45, 1.20, 1.65) * crisp_reflection * 0.10;

	// Colour transitions remain broad and unoutlined, like layered enamel.


	// Bright inner nucleus and all existing landing/COMBO/streak responses.
	float core_pulse = 0.5 + 0.5 * sin(time * 1.75);
	float core_radius = mix(0.220, 0.250, core_pulse)
		* (1.0 + combo_blend * 0.06 + combo_energy * 0.035
		+ landing_charge * 0.10 + combo_hit * 0.08 + streak_hit * 0.05);
	float core_glow = exp(-pow(d / (core_radius * (2.05 + combo_energy * 0.30)), 2.0));
	float core_fill = exp(-pow(d / (core_radius * (1.08 + combo_energy * 0.025)), 2.0));
	float core_hot = exp(-pow(d / (core_radius * 0.48), 2.0));

	vec3 quality_color;
	if (combo_core_quality == 2) {
		quality_color = vec3(3.6, 4.2, 4.7);
	} else if (combo_core_quality == 1) {
		quality_color = vec3(2.4, 0.48, 5.2);
	} else {
		quality_color = vec3(0.12, 1.55, 2.95);
	}
	vec3 live_core_color = mix(core_color, quality_color, combo_blend);
	// Good / Epic / Perfect tint gently colours the circular nucleus while
	// the quality ring remains the primary combo progression indicator.
	live_core_color = mix(live_core_color, combo_tint * 1.08, combo_energy * 0.16);
	live_core_color = mix(live_core_color, vec3(5.0, 4.7, 6.2), landing_flash * 0.58);
	live_core_color = mix(live_core_color, vec3(5.0, 2.25, 0.28), streak_hit * 0.68);
	vec3 live_outer_core = mix(outer_core_color, combo_tint, combo_energy * 0.24);
	color += live_outer_core * core_glow * (
		0.18 + landing_charge * 0.08 + combo_hit * 0.16 + combo_energy * 0.075
	);
	color = mix(color, live_core_color, core_fill * 0.94);
	color = mix(color, vec3(1.75, 1.55, 2.25), core_hot * 0.42);
	color += live_core_color * core_hot * 0.24;

	// Rear emission remains directional and tied to the existing trail system.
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

	// Combo quality adds a quiet colour accent to the existing swirl bevels
	// and outer contour; the separate three-segment quality ring stays primary.
	color += combo_tint * current_bevel * combo_energy * 0.035;
	color += mix(rim_color, combo_tint, 0.42) * rim_band * combo_energy * 0.052;
	color += vec3(5.0, 2.25, 0.28) * core_glow * streak_hit * 0.08;
	color += vec3(1.5, 1.7, 2.0) * core_glow * combo_hit * 0.08;

	COLOR = vec4(color, mask);
}
