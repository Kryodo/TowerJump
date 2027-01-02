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

float star4(vec2 p, vec2 center, float size, float rotation) {
	vec2 q = p - center;
	float c = cos(rotation);
	float s = sin(rotation);
	q = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
	float horizontal = (
		1.0 - smoothstep(size * 0.54, size, abs(q.x))
	) * (
		1.0 - smoothstep(size * 0.075, size * 0.22, abs(q.y))
	);
	float vertical = (
		1.0 - smoothstep(size * 0.54, size, abs(q.y))
	) * (
		1.0 - smoothstep(size * 0.075, size * 0.22, abs(q.x))
	);
	float center_glint = 1.0 - smoothstep(size * 0.12, size * 0.40, length(q));
	return max(max(horizontal, vertical), center_glint);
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

	// Stylized nebula: broad, connected colour clouds drift through a deep
	// violet shell. Warped low-frequency fields create large organic formations;
	// the secondary noise only roughens their edges, never turns them into grain.
	vec2 cosmic_uv = vec2(
		p.x * 0.92 + p.y * 0.39,
		-p.x * 0.39 + p.y * 0.92
	);
	float cosmic_drift = time * 0.045;
	float nebula_warp_a = fbm2(
		cosmic_uv * 2.35 + vec2(cosmic_drift, -cosmic_drift * 0.72)
	);
	float nebula_warp_b = fbm2(
		cosmic_uv * 4.10 + vec2(-cosmic_drift * 0.84, cosmic_drift * 1.18)
	);
	float nebula_detail = fbm2(
		cosmic_uv * 5.2 + vec2(time * 0.026, -time * 0.032)
	);
	vec2 nebula_uv = cosmic_uv
		+ vec2(nebula_warp_a - 0.44, nebula_warp_b - 0.44) * 0.34;

	// Three large cloud formations overlap and blend into one another:
	// a rose cloud, a cyan cloud and a lavender cloud.
	float cloud_roughness = (nebula_detail - 0.44) * 0.52
		+ (nebula_warp_b - 0.44) * 0.16;
	float pink_field = length(
		(nebula_uv - vec2(-0.34, -0.13)) / vec2(0.78, 0.48)
	) + cloud_roughness;
	float cyan_field = length(
		(nebula_uv - vec2(0.34, 0.20)) / vec2(0.74, 0.55)
	) + cloud_roughness * 0.92;
	float lavender_field = length(
		(nebula_uv - vec2(-0.02, 0.49)) / vec2(0.88, 0.42)
	) + cloud_roughness * 0.86;

	float interior = 1.0 - smoothstep(0.54, 0.98, d);
	float pink_cloud = (1.0 - smoothstep(0.68, 1.20, pink_field)) * interior;
	float cyan_cloud = (1.0 - smoothstep(0.70, 1.23, cyan_field)) * interior;
	float lavender_cloud = (1.0 - smoothstep(0.68, 1.20, lavender_field)) * interior;

	// Cloud cores keep colour rich; their outer density falls into violet haze.
	float pink_core = 1.0 - smoothstep(0.24, 0.92, pink_field);
	float cyan_core = 1.0 - smoothstep(0.24, 0.92, cyan_field);
	float lavender_core = 1.0 - smoothstep(0.22, 0.90, lavender_field);

	vec3 pink_nebula = mix(
		current_pink,
		vec3(1.12, 0.28, 0.82),
		pink_core * 0.28
	);
	vec3 cyan_nebula = mix(
		current_cyan,
		vec3(0.20, 1.02, 1.42),
		cyan_core * 0.22
	);
	vec3 lavender_nebula = mix(
		current_lavender,
		vec3(0.94, 0.72, 1.30),
		lavender_core * 0.24
	);

	// A subdued indigo foundation leaves enough negative space for the clouds.
	float cosmic_body = 0.5 + 0.5 * sin(
		cosmic_uv.x * 1.55 - cosmic_uv.y * 1.2 + time * 0.08
	);
	vec3 pigment = mix(shell_base, shell_mid, 0.16 + cosmic_body * 0.24);
	pigment = mix(pigment, pink_nebula, pink_cloud * 0.82);
	pigment = mix(pigment, cyan_nebula, cyan_cloud * 0.84);
	pigment = mix(pigment, lavender_nebula, lavender_cloud * 0.78);

	// Soft cloud-edge bands provide illustrated volume after the sphere lighting.
	float pink_edge = exp(-pow((pink_field - 0.82) / 0.16, 2.0)) * pink_cloud;
	float cyan_edge = exp(-pow((cyan_field - 0.84) / 0.16, 2.0)) * cyan_cloud;
	float lavender_edge = exp(-pow((lavender_field - 0.82) / 0.16, 2.0)) * lavender_cloud;
	float nebula_highlight_edge = pink_edge + cyan_edge + lavender_edge;
	float nebula_shadow_edge = max(pink_edge, max(cyan_edge, lavender_edge));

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

	float nebula_light_response = smoothstep(0.12, 0.78, diffuse);
	vec3 nebula_edge_color = (
		pink_nebula * pink_edge
		+ cyan_nebula * cyan_edge
		+ lavender_nebula * lavender_edge
	) / max(nebula_highlight_edge, 0.001);
	color += nebula_edge_color * nebula_highlight_edge
		* nebula_light_response * 0.105;
	color = mix(
		color,
		color * vec3(0.62, 0.49, 0.88),
		nebula_shadow_edge * (1.0 - nebula_light_response) * 0.11
	);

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

	// Four small four-point stars are embedded in the cloud formations.
	// Their glow is restrained so the orb stays toon-arcade, not photoreal space.
	float star_a = star4(p, vec2(-0.55, -0.37), 0.070, 0.18);
	float star_b = star4(p, vec2(0.55, -0.28), 0.055, -0.22);
	float star_c = star4(p, vec2(0.30, 0.61), 0.064, 0.12);
	float star_d = star4(p, vec2(-0.54, 0.49), 0.048, -0.30);
	float star_points = max(max(star_a, star_b), max(star_c, star_d));
	float star_twinkle = 0.82 + 0.18 * sin(time * 2.1 + 0.7);
	float star_visibility = smoothstep(0.08, 0.42, diffuse);
	float star_glow = exp(-pow(length(p - vec2(-0.55, -0.37)) / 0.15, 2.0)) * star_a
		+ exp(-pow(length(p - vec2(0.55, -0.28)) / 0.13, 2.0)) * star_b
		+ exp(-pow(length(p - vec2(0.30, 0.61)) / 0.14, 2.0)) * star_c
		+ exp(-pow(length(p - vec2(-0.54, 0.49)) / 0.12, 2.0)) * star_d;
	color += vec3(0.70, 0.86, 1.35) * star_glow * star_visibility * 0.16;
	color = mix(
		color,
		vec3(1.35, 1.22, 1.60),
		star_points * star_twinkle * star_visibility * 0.56
	);

	// Colour transitions remain broad and unoutlined, like layered enamel.


	// Bright inner nucleus and all existing landing/COMBO/streak responses.
	float core_pulse = 0.5 + 0.5 * sin(time * 1.75);
	float core_radius = mix(0.220, 0.250, core_pulse)
		* (1.0 + combo_blend * 0.06 + landing_charge * 0.10
		+ combo_hit * 0.08 + streak_hit * 0.05);
	float core_glow = exp(-pow(d / (core_radius * 2.05), 2.0));
	float core_fill = exp(-pow(d / (core_radius * 1.08), 2.0));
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
	live_core_color = mix(live_core_color, vec3(5.0, 4.7, 6.2), landing_flash * 0.58);
	live_core_color = mix(live_core_color, vec3(5.0, 2.25, 0.28), streak_hit * 0.68);
	color += outer_core_color * core_glow * (0.18 + landing_charge * 0.08 + combo_hit * 0.16);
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

	// Existing combo, landing and streak feedback stays layered over the orb.
	color += combo_tint * rim_band * combo_energy * 0.03;
	color += vec3(5.0, 2.25, 0.28) * core_glow * streak_hit * 0.08;
	color += vec3(1.5, 1.7, 2.0) * core_glow * combo_hit * 0.08;

	COLOR = vec4(color, mask);
}
