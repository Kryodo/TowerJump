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
		core_color = vec3(3.9, 3.15, 5.7);
		outer_core_color = vec3(0.72, 0.52, 1.72);
		gloss_color = vec3(1.22, 0.84, 1.72);
		glint_color = vec3(2.35, 1.92, 3.0);
		confirmation_color = vec3(5.0, 4.65, 6.2);
		rim_color = vec3(0.96, 0.52, 1.72);
	} else {
		shell_shadow = vec3(0.008, 0.045, 0.20);
		shell_mid = vec3(0.025, 0.28, 0.78);
		shell_light = vec3(0.08, 0.72, 1.28);
		living_accent = vec3(0.16, 0.95, 1.52);
		core_color = vec3(3.0, 4.8, 6.2);
		outer_core_color = vec3(0.04, 1.1, 2.65);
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

	// Subtle opalescent reflections move across the existing filled gel body.
	// Broad, warped color fields preserve the original purple foundation rather
	// than replacing it with a hollow glass shell or a full rainbow gradient.
	float opal_a = fbm2(
		organic_p * 2.15 + vec2(time * 0.060, -time * 0.044)
	);
	float opal_b = fbm2(
		organic_p * 3.55 + vec2(-time * 0.052, time * 0.061)
	);
	float opal_detail = fbm2(
		organic_p * 1.45 + vec2(time * 0.034, time * 0.029)
	);
	float opal_axis = clamp(
		0.50 + organic_p.x * 0.27 - organic_p.y * 0.16
		+ (opal_a - 0.5) * 0.62 + (opal_b - 0.5) * 0.20,
		0.0,
		1.0
	);

	vec3 opal_cyan = vec3(0.18, 0.76, 1.12);
	vec3 opal_blue = vec3(0.24, 0.48, 1.02);
	vec3 opal_lavender = vec3(0.78, 0.48, 1.16);
	vec3 opal_pink = vec3(1.02, 0.40, 0.88);
	vec3 opal_color = mix(
		opal_cyan,
		opal_blue,
		smoothstep(0.08, 0.48, opal_axis)
	);
	opal_color = mix(
		opal_color,
		opal_lavender,
		smoothstep(0.34, 0.78, opal_axis)
	);
	opal_color = mix(
		opal_color,
		opal_pink,
		smoothstep(0.68, 0.98, opal_axis)
	);

	float opal_cloud = smoothstep(
		0.30,
		0.74,
		opal_a * 0.52 + opal_b * 0.30 + opal_detail * 0.18
	);
	float opal_strength = body_light
		* (0.12 + opal_cloud * 0.18)
		* (0.84 + 0.16 * sin(time * 0.42 + opal_detail * 3.0));
	color = mix(color, opal_color, opal_strength * 0.52);
	color += opal_color * opal_strength * 0.075;

	// The perimeter is a wide, feathered color bloom, not a precise ring.
	float soft_rim = exp(-pow((d - 0.835) / 0.145, 2.0));
	color += rim_color * soft_rim * (0.085 + 0.028 * rim_breath);
	color += combo_tint * soft_rim * combo_energy * 0.055;

	// A broad luminous nucleus and soft surrounding aura blend into the body.
	float core_pulse = 0.5 + 0.5 * sin(time * 1.8);
	float core_radius = mix(0.226, 0.260, core_pulse)
		* (1.0 + combo_blend * 0.10 + landing_charge * 0.20
		+ combo_hit * 0.15 + streak_hit * 0.07);
	float core_glow = exp(-pow(d / (core_radius * 2.20), 2.0));
	float core_fill = exp(-pow(d / (core_radius * 1.14), 2.0));
	float core_hot = exp(-pow(d / (core_radius * 0.50), 2.0));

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

	color += outer_core_color * core_glow * (0.20 + landing_charge * 0.14
		+ combo_hit * 0.32 + streak_hit * 0.16);
	color = mix(color, live_core_color * (0.78 + core_pulse * 0.11),
		core_fill * 0.62);
	color += live_core_color * core_hot * 0.18;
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
