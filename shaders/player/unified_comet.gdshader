shader_type canvas_item;

// Toon arcade energy ribbon.
// One continuous membrane with cel-lit volume, symmetric side highlights,
// bold flowing colour bands and a lightweight translucent body.

uniform int palette_mode = 0;
uniform float fragment_alpha_boost = 1.0;
uniform float flow_speed = 0.9;
uniform float surface_flow_strength : hint_range(0.0, 0.5) = 0.22;
uniform float pulse_progress = -1.0;
uniform float pulse_strength = 0.0;
uniform float jump_boost_progress = -1.0;
uniform float jump_boost_strength = 0.0;
uniform float landing_kick_progress = 0.0;
uniform float landing_kick_strength = 0.0;
uniform float combo_energy = 0.0;
uniform vec3 combo_tint = vec3(0.24, 1.02, 1.42);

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
	vec4 authored_line_color = COLOR;
	float along = clamp(UV.x, 0.0, 1.0);
	float across = clamp(UV.y, 0.0, 1.0);
	float signed_side = across * 2.0 - 1.0;
	float side = abs(signed_side);
	float time = TIME * flow_speed * (1.0 + combo_energy * 0.34);

	// Symmetric rounded cross-section: depth and edge response are identical
	// on both shoulders, while colour currents can still drift organically.
	float depth = sqrt(max(1.0 - signed_side * signed_side, 0.0));
	vec3 pseudo_normal = normalize(vec3(side * 0.86, depth * 0.78, 0.62));
	vec3 light_direction = normalize(vec3(-0.20, 0.68, 0.72));
	vec3 half_vector = normalize(light_direction + vec3(0.0, 0.0, 1.0));
	float diffuse = max(dot(pseudo_normal, light_direction), 0.0);
	float toon_1 = smoothstep(0.08, 0.22, diffuse);
	float toon_2 = smoothstep(0.40, 0.56, diffuse);
	float toon_3 = smoothstep(0.72, 0.86, diffuse);
	float toon_light = 0.40 + toon_1 * 0.22 + toon_2 * 0.22 + toon_3 * 0.16;

	float specular_wide = pow(max(dot(pseudo_normal, half_vector), 0.0), 16.0);
	float specular_tight = pow(max(dot(pseudo_normal, half_vector), 0.0), 44.0);
	float edge_fade = 1.0 - smoothstep(0.94, 1.0, side);
	float edge_ink = smoothstep(0.70, 0.96, side);
	float edge_glow = exp(-pow((side - 0.82) / 0.11, 2.0));

	vec3 head_color;
	vec3 tail_color;
	vec3 lavender_color;
	vec3 rose_color;
	vec3 cyan_color;
	vec3 shadow_color;
	vec3 pulse_color;
	if (palette_mode == 1) {
		head_color = vec3(0.90, 0.30, 1.52);
		tail_color = vec3(0.19, 0.035, 0.52);
		lavender_color = vec3(1.48, 0.85, 2.05);
		rose_color = vec3(1.55, 0.36, 1.30);
		cyan_color = vec3(0.38, 1.15, 1.72);
		shadow_color = vec3(0.11, 0.025, 0.36);
		pulse_color = vec3(0.72, 1.5, 2.05);
	} else {
		head_color = vec3(0.10, 0.55, 1.25);
		tail_color = vec3(0.01, 0.09, 0.42);
		lavender_color = vec3(0.54, 1.08, 1.72);
		rose_color = vec3(0.12, 0.68, 1.30);
		cyan_color = vec3(0.40, 1.38, 1.90);
		shadow_color = vec3(0.015, 0.085, 0.34);
		pulse_color = vec3(0.85, 1.60, 2.20);
	}

	// Chunky liquid motion produces broad illustrated ribbons rather than
	// realistic glass noise or thin laser filaments.
	vec2 flow_uv = vec2(
		along * 5.4 - time * 0.62,
		side * 3.6 + sin(along * 4.6 - time * 0.45) * 0.34
	);
	float flow_a = fbm2(flow_uv);
	float flow_b = fbm2(flow_uv * 1.65 + vec2(-time * 0.18, time * 0.15));
	float flow_c = fbm2(flow_uv * 2.35 + vec2(time * 0.14, -time * 0.17));
	float warp = (flow_a - 0.5) * 3.2 + (flow_b - 0.5) * 1.7;
	float current_phase = along * 5.5 - time * 0.74
		+ side * 4.0 + sin(along * 5.0 - time * 0.35) * 0.72 + warp;
	float wave_a = 0.5 + 0.5 * sin(current_phase);
	float wave_b = 0.5 + 0.5 * sin(current_phase * 0.72 - 1.65 + flow_c * 1.1);
	float current_a = 1.0 - smoothstep(0.16, 0.38, abs(wave_a - 0.74));
	float current_b = 1.0 - smoothstep(0.20, 0.42, abs(wave_b - 0.68));
	float current_density = 0.70 + 0.30 * smoothstep(0.24, 0.78, flow_c);

	// Cel-shaded body with a strong coloured core and a darker outer bevel.
	vec3 base_color = mix(head_color, tail_color, smoothstep(0.08, 0.99, along));
	vec3 body_color = mix(shadow_color, base_color, 0.56 + depth * 0.30);
	body_color *= toon_light;
	body_color = mix(body_color, shadow_color, edge_ink * 0.36);

	// Bold internal energy bands are integrated into the same ribbon surface.
	vec3 current_color_a = mix(rose_color, lavender_color, 0.50 + 0.18 * sin(time * 0.55 + along * 3.0));
	vec3 current_color_b = mix(cyan_color, lavender_color, 0.30 + 0.20 * sin(time * 0.68 - along * 2.5));
	float current_mask_a = current_a * current_density * (0.55 + depth * 0.45);
	float current_mask_b = current_b * current_density * (0.52 + depth * 0.48);
	body_color = mix(body_color, current_color_a, current_mask_a * 0.42);
	body_color = mix(body_color, current_color_b, current_mask_b * 0.42);
	body_color += current_color_a * current_mask_a * 0.28;
	body_color += current_color_b * current_mask_b * 0.26;

	// Matching bright edge strips on both sides make the silhouette playful
	// and crisp without bringing back a separate contour object.
	float edge_sparkle = 0.74 + 0.26 * sin(along * 8.0 - time * 0.8 + flow_c * 2.0);
	body_color += lavender_color * edge_glow * edge_sparkle * 0.36;
	body_color += cyan_color * edge_glow * (0.10 + specular_wide * 0.22);
	body_color += lavender_color * (specular_wide * 0.11 + specular_tight * 0.22);
	body_color += cyan_color * exp(-pow((side - 0.67) / 0.075, 2.0))
		* smoothstep(0.30, 0.70, flow_b) * 0.22;

	// The head stays bright and connected to the orb, while the final section
	// keeps the approved gradual fade and exact zero-width geometry tip.
	float head_bloom = 1.0 + (1.0 - smoothstep(0.0, 0.28, along)) * 0.20;
	body_color *= head_bloom;
	body_color = mix(body_color, combo_tint, combo_energy * (0.08 + current_mask_a * 0.10));
	body_color += combo_tint * combo_energy * current_mask_b * 0.16;

	float pulse_gate = step(0.0, pulse_progress);
	float pulse_front = (
		1.0 - smoothstep(0.022, 0.105, abs(along - pulse_progress))
	) * pulse_strength * pulse_gate;
	float boost_gate = step(0.0, jump_boost_progress);
	float boost_front = (
		1.0 - smoothstep(0.014, 0.075, abs(along - jump_boost_progress))
	) * jump_boost_strength * boost_gate;
	float landing_wander = 0.018 * sin(across * 8.0 + time * 4.2)
		+ 0.009 * sin(across * 15.0 - time * 5.7);
	float landing_center = clamp(landing_kick_progress + landing_wander, 0.0, 1.0);
	float landing_gate = step(0.0, landing_kick_progress);
	float landing_front = (
		1.0 - smoothstep(0.018, 0.075, abs(along - landing_center))
	) * landing_kick_strength * landing_gate;
	float landing_wake = (
		1.0 - smoothstep(0.0, 0.23, max(along - landing_kick_progress, 0.0))
	) * landing_gate * landing_kick_strength;

	float pulse_total = pulse_front * 0.54 + boost_front * 0.68
		+ landing_front * 0.62 + landing_wake * 0.16;
	body_color = mix(body_color, pulse_color, clamp(pulse_total * 0.34, 0.0, 0.62));
	body_color += pulse_color * pulse_total * (0.16 + current_mask_a * 0.12);

	// Keep the airy translucent body, but let the cartoon current bands and
	// two-sided edge glints remain readable against the game background.
	float tail_fade = 1.0 - smoothstep(0.82, 1.0, along);
	float membrane_alpha = 0.19 + depth * 0.26
		+ current_mask_a * 0.065 + current_mask_b * 0.055 + edge_glow * 0.055;
	membrane_alpha *= edge_fade * tail_fade;
	float authored_opacity = clamp(authored_line_color.a / 0.46, 0.0, 1.0);
	membrane_alpha *= mix(0.82, 1.0, authored_opacity);
	membrane_alpha += (pulse_front * 0.050 + boost_front * 0.060 + landing_front * 0.055)
		* tail_fade * edge_fade;
	membrane_alpha = clamp(membrane_alpha * fragment_alpha_boost, 0.0, 0.86);

	COLOR = vec4(body_color, membrane_alpha);
}
