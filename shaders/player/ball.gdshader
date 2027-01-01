shader_type canvas_item;

// Dimensional arcade energy orb.
// The material stays playful and readable: an opaque enamel-like shell,
// broad internal plasma currents, soft spherical lighting and one linked
// emission region aligned to the live comet trail.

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

// Supplied by BallTrail from the same direction used by the actual ribbon.
uniform vec2 trail_direction = vec2(0.0, 1.0);
uniform float trail_emission_strength = 0.0;
uniform vec3 trail_emission_color = vec3(1.16, 0.42, 1.48);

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

	// Treat the round mask as the front hemisphere of a sphere. This gives
	// the orb a real light/shadow gradient without adding a fake outline.
	float sphere_depth = sqrt(max(1.0 - d * d, 0.0));
	vec3 normal = normalize(vec3(p, sphere_depth));
	vec3 light_direction = normalize(vec3(-0.48, -0.58, 0.66));
	vec3 view_direction = vec3(0.0, 0.0, 1.0);
	float diffuse = max(dot(normal, light_direction), 0.0);
	float toon_light = smoothstep(0.015, 0.78, diffuse);
	float soft_light = smoothstep(0.0, 0.98, diffuse);

	float breathing = 0.5 + 0.5 * sin(time * 1.28);
	float landing_charge = clamp(landing_anticipation, 0.0, 1.0);
	float landing_flash = clamp(landing_confirmation, 0.0, 1.0);
	float combo_blend = clamp(combo_core_blend, 0.0, 1.0);
	float combo_hit = clamp(combo_activation_flash, 0.0, 1.0);
	float streak_hit = clamp(streak_activation_flash, 0.0, 1.0);
	float combo_active_signal = clamp(combo_core_active, 0.0, 1.0);

	vec3 shell_shadow;
	vec3 shell_base;
	vec3 shell_light;
	vec3 shell_highlight;
	vec3 cyan_current;
	vec3 magenta_current;
	vec3 lavender_current;
	vec3 core_color;
	vec3 outer_core_color;
	vec3 confirmation_color;
	vec3 rim_color;

	if (palette_mode == 1) {
		// Indigo / violet skin: saturated, warm and unmistakably purple.
		shell_shadow = vec3(0.012, 0.006, 0.052);
		shell_base = vec3(0.070, 0.026, 0.205);
		shell_light = vec3(0.245, 0.105, 0.475);
		shell_highlight = vec3(0.78, 0.52, 1.26);
		cyan_current = vec3(0.12, 0.78, 1.42);
		magenta_current = vec3(1.08, 0.22, 0.94);
		lavender_current = vec3(0.60, 0.43, 1.34);
		core_color = vec3(3.55, 2.72, 5.25);
		outer_core_color = vec3(0.82, 0.31, 1.82);
		confirmation_color = vec3(5.0, 4.65, 6.2);
		rim_color = vec3(0.62, 0.33, 1.45);
	} else {
		shell_shadow = vec3(0.006, 0.028, 0.105);
		shell_base = vec3(0.018, 0.16, 0.44);
		shell_light = vec3(0.055, 0.43, 0.80);
		shell_highlight = vec3(0.48, 0.92, 1.28);
		cyan_current = vec3(0.12, 0.88, 1.42);
		magenta_current = vec3(0.36, 0.38, 1.18);
		lavender_current = vec3(0.34, 0.70, 1.28);
		core_color = vec3(2.8, 4.4, 5.7);
		outer_core_color = vec3(0.04, 1.05, 2.45);
		confirmation_color = vec3(4.7, 5.9, 6.5);
		rim_color = vec3(0.12, 0.88, 1.65);
	}

	// Soft toon-style body lighting: a readable shadow side, a broad lit
	// region, and a gently stepped transition rather than realistic glass.
	vec3 color = mix(shell_shadow, shell_base, smoothstep(0.02, 0.48, diffuse));
	color = mix(color, shell_light, toon_light * 0.72);
	color += shell_light * soft_light * 0.055;

	// A compact upper-left gloss patch and a wider curved reflection establish
	// the polished enamel surface without making the orb transparent.
	vec3 half_vector = normalize(light_direction + view_direction);
	float specular_wide = pow(max(dot(normal, half_vector), 0.0), 18.0);
	float specular_tight = pow(max(dot(normal, half_vector), 0.0), 58.0);
	float gloss_patch = exp(
		-pow((p.x + 0.34) / 0.38, 2.0)
		-pow((p.y + 0.39) / 0.22, 2.0)
	) * smoothstep(0.12, 0.72, sphere_depth);
	float gloss_arc_curve = p.y + 0.50 + p.x * 0.19 + 0.075 * p.x * p.x;
	float gloss_arc = exp(-pow(gloss_arc_curve / 0.060, 2.0))
		* smoothstep(-0.82, -0.40, p.x)
		* (1.0 - smoothstep(-0.04, 0.30, p.x));
	color += shell_highlight * gloss_patch * (0.26 + breathing * 0.035);
	color += shell_highlight * gloss_arc * 0.13;
	color += shell_highlight * (specular_wide * 0.14 + specular_tight * 0.48);

	// The edge rolls into a darker, coloured rim. Its highlight is broad and
	// soft, preserving a clean circular silhouette rather than a hard outline.
	float fresnel = pow(1.0 - clamp(normal.z, 0.0, 1.0), 2.35);
	float rim_band = exp(-pow((d - 0.855) / 0.12, 2.0));
	color *= 1.0 - fresnel * 0.16;
	color += rim_color * fresnel * (0.19 + 0.035 * rim_breath);
	color += rim_color * rim_band * (0.075 + 0.025 * rim_breath);
	color += combo_tint * rim_band * combo_energy * 0.045;

	// Animated domain warp moves through spherical coordinates, so the colour
	// currents bend around the volume instead of reading as flat surface paint.
	float cloud_a = fbm2(p * 3.1 + vec2(time * 0.105, -time * 0.073));
	float cloud_b = fbm2(p * 5.4 + vec2(-time * 0.082, time * 0.094));
	float fine_cloud = fbm2(p * 8.2 + vec2(time * 0.13, time * 0.10));
	float warp = (cloud_a - 0.48) * 0.34
		+ (cloud_b - 0.50) * 0.13
		+ (fine_cloud - 0.50) * 0.045;

	vec3 sphere_point = vec3(p, sphere_depth);
	float current_axis_a = sphere_point.y
		+ 0.245 * sin(sphere_point.x * 3.0 - time * 0.56 + sphere_point.z * 2.1)
		+ warp;
	float current_axis_b = sphere_point.x
		- 0.225 * sin(sphere_point.y * 3.2 + time * 0.47 + sphere_point.z * 1.8)
		- warp * 0.62;
	float current_axis_c = sphere_point.y * 0.72 - sphere_point.x * 0.54
		+ 0.17 * sin(sphere_point.z * 4.6 + sphere_point.x * 2.1 - time * 0.38)
		+ warp * 0.42;

	// Broad ribbons have soft edges and variable density. A few finer bright
	// filaments live within them, but the currents remain substantial and fluid.
	float current_a = exp(-pow(current_axis_a / 0.285, 2.0));
	float current_b = exp(-pow(current_axis_b / 0.245, 2.0));
	float current_c = exp(-pow(current_axis_c / 0.235, 2.0));
	float current_detail = 0.72 + 0.28 * smoothstep(0.28, 0.76, cloud_b + fine_cloud * 0.18);
	float depth_attenuation = 0.56 + 0.44 * smoothstep(0.02, 0.82, sphere_depth);
	float current_mask = clamp(
		(current_a * 0.43 + current_b * 0.39 + current_c * 0.24)
		* current_detail * depth_attenuation,
		0.0,
		1.0
	);

	vec3 current_color = cyan_current * current_a * 0.50
		+ magenta_current * current_b * 0.46
		+ lavender_current * current_c * 0.36;
	float current_luminance = current_mask * (0.30 + soft_light * 0.16);
	color = mix(color, current_color, clamp(current_mask * 0.43, 0.0, 0.48));
	color += current_color * current_luminance * 0.34;

	// Internal light softly scatters into the enamel, providing a sense that
	// the flowing energy is illuminating the orb from within.
	float inner_scatter = exp(-pow((d - 0.42) / 0.37, 2.0));
	color += (cyan_current * current_a * 0.24
		+ magenta_current * current_b * 0.20
		+ lavender_current * current_c * 0.18)
		* inner_scatter * depth_attenuation;

	// A compact luminous nucleus remains the focal point, but is embedded in
	// the body rather than appearing as a disconnected white dot.
	float core_pulse = 0.5 + 0.5 * sin(time * 1.75);
	float core_radius = mix(0.205, 0.235, core_pulse)
		* (1.0 + combo_blend * 0.08 + landing_charge * 0.16
		+ combo_hit * 0.12 + streak_hit * 0.06);
	float core_glow = exp(-pow(d / (core_radius * 1.92), 2.0));
	float core_fill = exp(-pow(d / (core_radius * 1.15), 2.0));
	float core_hot = exp(-pow(d / (core_radius * 0.56), 2.0));

	vec3 quality_color;
	if (combo_core_quality == 2) {
		quality_color = vec3(4.8, 5.8, 6.2);
	} else if (combo_core_quality == 1) {
		quality_color = vec3(3.0, 0.48, 7.2);
	} else {
		quality_color = vec3(0.06, 1.45, 2.75);
	}
	vec3 live_core_color = mix(core_color, quality_color, combo_blend);
	live_core_color = mix(live_core_color, confirmation_color,
		landing_flash * mix(0.76, 0.08, combo_active_signal));
	live_core_color = mix(live_core_color, vec3(5.0, 2.25, 0.28), streak_hit * 0.68);

	color += outer_core_color * core_glow * (
		0.20 + landing_charge * 0.15 + combo_hit * 0.34 + streak_hit * 0.17
	);
	color = mix(color, live_core_color * (0.78 + core_pulse * 0.12), core_fill * 0.63);
	color += live_core_color * core_hot * 0.17;
	color += confirmation_color * core_glow * landing_flash * 0.16;
	color += outer_core_color * exp(-pow((d - core_radius * 1.42) / 0.23, 2.0))
		* landing_flash * 0.15;

	// Directional emission is the actual trail's point of origin. A broad
	// internal stream leads toward the trailing edge and blooms at that rim.
	vec2 emission_direction = normalize(trail_direction);
	vec2 radial_direction = p / max(d, 0.001);
	float emission_alignment = dot(radial_direction, emission_direction);
	float emission_edge_gate = smoothstep(0.42, 0.78, d);
	float emission_hotspot = exp(-pow((1.0 - emission_alignment) / 0.235, 2.0))
		* emission_edge_gate;
	float emission_axis = dot(p, emission_direction);
	float emission_cross_axis = abs(p.x * emission_direction.y - p.y * emission_direction.x);
	float emission_stream = exp(-pow(emission_cross_axis / 0.34, 2.0))
		* smoothstep(-0.18, 0.62, emission_axis)
		* (0.62 + 0.38 * sphere_depth);
	float emission_strength = clamp(trail_emission_strength, 0.0, 1.0);
	float linked_emission = (emission_stream * 0.52 + emission_hotspot * 0.92)
		* emission_strength;

	color = mix(color, trail_emission_color, clamp(linked_emission * 0.44, 0.0, 0.62));
	color += trail_emission_color * emission_stream * emission_strength * 0.25;
	color += trail_emission_color * emission_hotspot * emission_strength * 0.72;

	// State accents remain layered over the material and don't alter its shape.
	color += combo_tint * core_glow * combo_hit * 0.10;
	color += vec3(5.0, 2.25, 0.28) * core_glow * streak_hit * 0.08;

	COLOR = vec4(color, mask);
}
