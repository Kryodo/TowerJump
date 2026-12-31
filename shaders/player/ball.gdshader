shader_type canvas_item;

uniform int palette_mode = 0;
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
	float angle = atan(p.y, p.x);

	// A tiny living wobble softens the perfect-circle silhouette without
	// changing the gameplay collision or making the orb look misshapen.
	float edge_wobble = sin(angle * 3.0 + time * 0.72) * 0.014
		+ sin(angle * 5.0 - time * 0.51 + 1.2) * 0.008;
	vec2 organic_p = p / (1.0 + edge_wobble);
	float d = length(organic_p);
	vec2 sample_uv = clamp(organic_p * 0.5 + 0.5, vec2(0.0), vec2(1.0));
	float mask = texture(TEXTURE, sample_uv).a;

	float breathing = 0.5 + 0.5 * sin(time * 1.35);
	float landing_charge = clamp(landing_anticipation, 0.0, 1.0);
	float landing_flash = clamp(landing_confirmation, 0.0, 1.0);
	float combo_blend = clamp(combo_core_blend, 0.0, 1.0);
	float combo_hit = clamp(combo_activation_flash, 0.0, 1.0);
	float streak_hit = clamp(streak_activation_flash, 0.0, 1.0);
	float combo_active_signal = clamp(combo_core_active, 0.0, 1.0);

	vec3 shell_shadow;
	vec3 shell_mid;
	vec3 shell_light;
	vec3 living_accent;
	vec3 core_color;
	vec3 outer_core_color;
	vec3 gloss_color;
	vec3 glint_color;
	vec3 confirmation_color;
	vec3 rim_color;

	if (palette_mode == 1) {
		shell_shadow = vec3(0.045, 0.018, 0.17);
		shell_mid = vec3(0.32, 0.075, 0.78);
		shell_light = vec3(0.78, 0.29, 1.28);
		living_accent = vec3(0.25, 0.82, 1.58);
		core_color = vec3(3.15, 2.75, 4.65);
		outer_core_color = vec3(0.52, 0.82, 1.78);
		gloss_color = vec3(1.22, 0.84, 1.72);
		glint_color = vec3(2.35, 1.92, 3.0);
		confirmation_color = vec3(5.0, 4.65, 6.2);
		rim_color = vec3(0.62, 0.62, 1.62);
	} else {
		shell_shadow = vec3(0.008, 0.045, 0.20);
		shell_mid = vec3(0.025, 0.28, 0.78);
		shell_light = vec3(0.08, 0.72, 1.28);
		living_accent = vec3(0.16, 0.95, 1.52);
		core_color = vec3(2.65, 4.15, 5.65);
		outer_core_color = vec3(0.18, 1.02, 2.45);
		gloss_color = vec3(0.72, 1.42, 2.2);
		glint_color = vec3(1.6, 2.5, 3.3);
		confirmation_color = vec3(4.7, 5.9, 6.5);
		rim_color = vec3(0.18, 1.18, 2.2);
	}

	// Broad candy-colored body shading replaces the old dark spherical shell
	// and narrow neon outline with a softer, almost gel-like surface.
	float body_light = 1.0 - smoothstep(0.08, 1.02, d);
	float cloud_a = fbm2(organic_p * 2.8 + vec2(time * 0.10, -time * 0.075));
	float cloud_b = fbm2(organic_p * 4.1 + vec2(-time * 0.07, time * 0.09));
	float soft_cloud = smoothstep(0.31, 0.77, cloud_a * 0.62 + cloud_b * 0.38);
	float top_light = 1.0 - smoothstep(-0.68, 0.48, organic_p.y);
	vec3 color = mix(shell_shadow, shell_mid, 0.48 + body_light * 0.34);
	color = mix(color, shell_light, top_light * body_light * 0.38);
	color += shell_light * soft_cloud * (0.12 + body_light * 0.17);
	color += living_accent * exp(-pow((organic_p.x - 0.34) / 0.48, 2.0)
		- pow((organic_p.y + 0.02) / 0.62, 2.0)) * 0.15;

	// A genuinely moving, domain-warped opalescent field. Two layers of
	// animated vector noise bend the colour currents so hues form broad,
	// connected organic regions instead of a fixed left-to-right gradient.
	vec2 opal_domain = organic_p * 2.25;
	vec2 opal_warp_primary = vec2(
		fbm2(opal_domain + vec2(time * 0.055, -time * 0.041)),
		fbm2(opal_domain + vec2(5.2 + time * 0.032, 2.8 - time * 0.057))
	);
	vec2 warped_domain = opal_domain
		+ (opal_warp_primary - vec2(0.44)) * 2.35;

	vec2 opal_warp_secondary = vec2(
		fbm2(warped_domain * 1.45 + vec2(8.4 - time * 0.040, time * 0.036)),
		fbm2(warped_domain * 1.45 + vec2(-3.7 + time * 0.030, 6.1 - time * 0.046))
	);
	warped_domain += (opal_warp_secondary - vec2(0.44)) * 1.25;

	// Sample the warped field at two scales. Their changing relationship
	// continuously advects and reshapes the colour regions over time.
	float opal_flow_a = fbm2(
		warped_domain * 1.10 + vec2(time * 0.030, -time * 0.026)
	);
	float opal_flow_b = fbm2(
		warped_domain * 2.05 + vec2(-time * 0.045, time * 0.038)
	);
	float opal_phase = fract(opal_flow_a * 3.15 + opal_flow_b * 1.75);
	float opal_cloud = smoothstep(
		0.30,
		0.70,
		opal_flow_a * 0.58 + opal_flow_b * 0.42
	);

	vec3 opal_cyan = vec3(0.12, 0.88, 1.46);
	vec3 opal_blue = vec3(0.20, 0.50, 1.26);
	vec3 opal_lavender = vec3(0.78, 0.48, 1.38);
	vec3 opal_pink = vec3(1.14, 0.36, 1.02);
	if (palette_mode != 1) {
		opal_cyan = vec3(0.10, 0.92, 1.50);
		opal_blue = vec3(0.16, 0.56, 1.30);
		opal_lavender = vec3(0.72, 0.60, 1.40);
		opal_pink = vec3(1.05, 0.46, 1.18);
	}

	// A cyclic four-colour ramp wraps continuously from pink back to cyan.
	// Every transition is smooth, so the current never resolves into hard bands.
	float palette_position = opal_phase * 4.0;
	vec3 opal_color;
	if (palette_position < 1.0) {
		opal_color = mix(
			opal_cyan,
			opal_blue,
			smoothstep(0.0, 1.0, palette_position)
		);
	} else if (palette_position < 2.0) {
		opal_color = mix(
			opal_blue,
			opal_lavender,
			smoothstep(1.0, 2.0, palette_position)
		);
	} else if (palette_position < 3.0) {
		opal_color = mix(
			opal_lavender,
			opal_pink,
			smoothstep(2.0, 3.0, palette_position)
		);
	} else {
		opal_color = mix(
			opal_pink,
			opal_cyan,
			smoothstep(3.0, 4.0, palette_position)
		);
	}

	float opal_mask = 1.0 - smoothstep(0.91, 0.985, d);
	float opal_breath = 0.96 + 0.04 * sin(time * 0.52 + opal_flow_b * 2.2);
	float opal_blend = opal_mask
		* (0.78 + opal_cloud * 0.18)
		* opal_breath;

	// The colour field now defines almost the entire filled interior. The
	// original purple remains as a subtle material undertone and thin membrane.
	color = mix(color, opal_color, opal_blend);
	color += opal_color * opal_mask * opal_cloud * 0.10;

	// Soft pearlescent glints follow the same moving field rather than a fixed
	// spatial gradient, adding light without creating a separate stripe.
	float opal_sheen = smoothstep(0.46, 0.72, opal_flow_b)
		* (1.0 - smoothstep(0.88, 0.985, d));
	vec3 opal_sheen_color = mix(opal_cyan, opal_pink, opal_phase);
	color += opal_sheen_color * opal_sheen * 0.10;

	// The perimeter is a wide, feathered color bloom, not a precise ring.
	float soft_rim = exp(-pow((d - 0.835) / 0.145, 2.0));
	color += rim_color * soft_rim * (0.10 + 0.035 * rim_breath);
	color += combo_tint * soft_rim * combo_energy * 0.055;

	// A broad luminous nucleus and soft surrounding aura blend into the body.
	float core_pulse = 0.5 + 0.5 * sin(time * 1.8);
	float core_radius = mix(0.214, 0.246, core_pulse)
		* (1.0 + combo_blend * 0.10 + landing_charge * 0.20
		+ combo_hit * 0.15 + streak_hit * 0.07);
	float core_glow = exp(-pow(d / (core_radius * 2.58), 2.0));
	float core_fill = exp(-pow(d / (core_radius * 1.10), 2.0));
	float core_hot = exp(-pow(d / (core_radius * 0.46), 2.0));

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

	color += outer_core_color * core_glow * (0.34 + landing_charge * 0.14
		+ combo_hit * 0.30 + streak_hit * 0.14);
	color = mix(color, live_core_color * (0.75 + core_pulse * 0.10),
		core_fill * 0.62);
	color += live_core_color * core_hot * 0.16;
	color += confirmation_color * core_glow * landing_flash * 0.18;
	color += outer_core_color * exp(-pow((d - core_radius * 1.42) / 0.24, 2.0))
		* landing_flash * 0.18;

	// Glossy, soft-edged highlight patches make the energy feel like a tactile
	// gel sphere. Their reflections are broad and curved rather than metallic.
	vec2 gloss_delta = organic_p - vec2(-0.30, -0.34);
	float gloss_patch = exp(-pow(gloss_delta.x / 0.34, 2.0)
		- pow(gloss_delta.y / 0.20, 2.0));
	color += gloss_color * gloss_patch * (0.20 + breathing * 0.045);

	float gloss_arc_curve = organic_p.y + 0.48 + organic_p.x * 0.20
		+ 0.10 * organic_p.x * organic_p.x;
	float gloss_arc = exp(-pow(gloss_arc_curve / 0.073, 2.0))
		* smoothstep(-0.80, -0.36, organic_p.x)
		* (1.0 - smoothstep(0.02, 0.34, organic_p.x));
	color += gloss_color * gloss_arc * 0.18;

	vec2 glint_delta = organic_p - vec2(-0.18, -0.48);
	float glint = exp(-pow(glint_delta.x / 0.10, 2.0)
		- pow(glint_delta.y / 0.075, 2.0));
	color += glint_color * glint * 0.19;

	vec2 lower_glint_delta = organic_p - vec2(0.40, 0.31);
	float lower_glint = exp(-pow(lower_glint_delta.x / 0.16, 2.0)
		- pow(lower_glint_delta.y / 0.10, 2.0));
	color += gloss_color * lower_glint * body_light * 0.10;

	COLOR = vec4(color, mask);
}
