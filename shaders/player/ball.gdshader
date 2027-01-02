shader_type canvas_item;

// Toon-arcade energy orb: opaque, dimensional enamel with an abstract flowing
// pigment pattern, compact inner nucleus and a crisp coloured silhouette rim.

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
		shell_shadow = vec3(0.016, 0.003, 0.054);
		shell_base = vec3(0.145, 0.022, 0.335);
		shell_mid = vec3(0.405, 0.082, 0.710);
		shell_light = vec3(0.705, 0.315, 0.970);
		shell_gloss = vec3(1.05, 0.91, 1.18);
		current_cyan = vec3(0.075, 0.70, 0.98);
		current_pink = vec3(0.98, 0.15, 0.63);
		current_lavender = vec3(0.65, 0.43, 1.02);
		core_color = vec3(0.86, 0.73, 1.18);
		outer_core_color = vec3(0.17, 0.045, 0.40);
		rim_color = vec3(0.72, 0.48, 1.08);
		ink_color = vec3(0.010, 0.001, 0.032);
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

	// Broad, offset colour currents travel across the sphere like painted energy.
	// Their curved paths deliberately avoid a radial lollipop/candy spiral.
	float cloud_warp = (fbm2(p * 2.25 + vec2(time * 0.045, -time * 0.035)) - 0.24) * 0.55;
	float flow_a = p.y - (
		0.25 * sin(p.x * 2.25 + time * 0.16)
		- 0.20 * p.x - 0.20 + cloud_warp * 0.18
	);
	float flow_b = p.x - (
		0.24 * sin(p.y * 2.55 - time * 0.13)
		+ 0.17 * p.y + 0.34 - cloud_warp * 0.14
	);
	float current_a = 1.0 - smoothstep(0.13, 0.36, abs(flow_a));
	float current_b = 1.0 - smoothstep(0.11, 0.32, abs(flow_b));
	current_a *= 1.0 - smoothstep(0.57, 0.96, d);
	current_b *= 1.0 - smoothstep(0.38, 0.88, d);

	float body_noise = fbm2(p * 2.05 + vec2(time * 0.035, time * 0.022));
	vec3 pigment = mix(shell_base, shell_mid, 0.28 + body_noise * 0.25);
	vec3 current_color_a = mix(
		current_pink,
		current_lavender,
		0.36 + 0.22 * sin(time * 0.36 + p.x * 2.0)
	);
	vec3 current_color_b = mix(
		current_cyan,
		current_lavender,
		0.25 + 0.20 * sin(time * 0.42 - p.y * 2.0)
	);
	pigment = mix(pigment, current_color_a, current_a * 0.78);
	pigment = mix(pigment, current_color_b, current_b * 0.74);

	// Spherical enamel lighting: chromatic plum shadow, full central midtone,
	// and a broad lit plane that wraps naturally across every pigment region.
	float shadow_transition = smoothstep(0.025, 0.54, diffuse);
	float light_transition = smoothstep(0.42, 0.88, diffuse);
	vec3 shadow_pigment = mix(
		shell_shadow,
		pigment * vec3(0.58, 0.46, 0.82),
		0.74
	);
	vec3 color = mix(shadow_pigment, pigment, shadow_transition);
	color = mix(color, pigment * vec3(1.12, 1.08, 1.20), light_transition * 0.60);
	float broad_toon_light = smoothstep(0.57, 0.88, diffuse);
	color += shell_light * broad_toon_light * 0.035;

	// Dark contour and a bright, narrow coloured rim define the actual ball shape.
	float edge_contour = smoothstep(0.74, 0.985, d);
	color = mix(color, ink_color, edge_contour * 0.17);
	float fresnel = pow(1.0 - clamp(normal.z, 0.0, 1.0), 2.15);
	color = mix(color, ink_color, fresnel * 0.075);

	float rim_line = exp(-pow((d - 0.925) / 0.032, 2.0));
	float rim_soft = exp(-pow((d - 0.885) / 0.075, 2.0));
	float rim_arc = 0.5 + 0.5 * sin(atan(p.y, p.x) * 2.0 + 0.45);
	vec3 rim_tint = mix(
		shell_gloss,
		mix(rim_color, current_cyan, 0.30 + rim_arc * 0.28),
		0.34
	);
	color = mix(color, rim_tint, clamp(rim_line * 0.76 + rim_soft * 0.11, 0.0, 0.82));
	color += rim_color * rim_soft * (0.022 + rim_breath * 0.012);

	// A broad enamel highlight and a small crisp glint add a tactile toy-like finish.
	float gloss_patch_distance = length(
		(p - vec2(-0.35, -0.40)) / vec2(0.60, 0.38)
	);
	float gloss_patch = 1.0 - smoothstep(0.43, 1.06, gloss_patch_distance);
	gloss_patch *= smoothstep(0.10, 0.62, diffuse);
	color = mix(color, shell_gloss, gloss_patch * 0.20);

	float gloss_dash = exp(-pow((p.y + 0.66 + p.x * 0.12) / 0.064, 2.0))
		* smoothstep(-0.82, -0.54, p.x)
		* (1.0 - smoothstep(-0.12, 0.18, p.x));
	color += shell_gloss * gloss_dash * 0.075;

	// A compact nucleus restores the character's inner energy without dominating
	// the surface or creating a large candy-like central disc.
	float core_pulse = 0.5 + 0.5 * sin(time * 1.75);
	float core_radius = mix(0.145, 0.168, core_pulse)
		* (1.0 + combo_blend * 0.05 + landing_charge * 0.08
		+ combo_hit * 0.07 + streak_hit * 0.04);
	float core_glow = exp(-pow(d / (core_radius * 2.05), 2.0));
	float core_fill = exp(-pow(d / (core_radius * 1.12), 2.0));
	float core_hot = exp(-pow(d / (core_radius * 0.50), 2.0));
	float core_ridge = exp(-pow((d - core_radius * 1.34) / (core_radius * 0.20), 2.0));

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
	color += outer_core_color * core_glow * (0.055 + landing_charge * 0.055 + combo_hit * 0.12);
	color = mix(color, live_core_color, core_fill * 0.60);
	color += live_core_color * core_hot * 0.10;
	color += current_cyan * core_ridge * 0.055;

	// Directional rear emission remains connected to the shared trail system.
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

	// Combo, landing and streak feedback remain layered over the orb.
	color += combo_tint * rim_line * combo_energy * 0.03;
	color += vec3(5.0, 2.25, 0.28) * core_glow * streak_hit * 0.08;
	color += vec3(1.5, 1.7, 2.0) * core_glow * combo_hit * 0.08;

	COLOR = vec4(color, mask);
}
