shader_type canvas_item;

// Translucent, dimensional comet ribbon.
// Depth comes from the shaded thickness of one continuous energy membrane,
// with refractive-looking edge reflections and flowing light inside its volume.
// This is one coherent ribbon surface, not separately attached wisps.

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
	float side = abs(across * 2.0 - 1.0);
	float signed_side = across * 2.0 - 1.0;
	float time = TIME * flow_speed * (1.0 + combo_energy * 0.34);

	// A rounded cross-section gives the flat mesh the optical thickness of a
	// soft glass/plasma ribbon. The outer edge rolls into a darker bevel.
	float depth = sqrt(max(1.0 - signed_side * signed_side, 0.0));
	vec3 pseudo_normal = normalize(vec3(signed_side * 0.88, depth * 0.74, 0.62));
	vec3 light_direction = normalize(vec3(-0.38, 0.70, 0.62));
	vec3 half_vector = normalize(light_direction + vec3(0.0, 0.0, 1.0));
	float diffuse = max(dot(pseudo_normal, light_direction), 0.0);
	float specular_wide = pow(max(dot(pseudo_normal, half_vector), 0.0), 16.0);
	float specular_tight = pow(max(dot(pseudo_normal, half_vector), 0.0), 48.0);
	float edge_fresnel = pow(1.0 - depth, 2.2);
	float edge_reflection = exp(-pow((side - 0.83) / 0.085, 2.0));
	float edge_fade = 1.0 - smoothstep(0.88, 1.0, side);

	vec3 head_color;
	vec3 tail_color;
	vec3 lavender_color;
	vec3 rose_color;
	vec3 cyan_color;
	vec3 deep_refraction_color;
	vec3 pulse_color;
	if (palette_mode == 1) {
		head_color = vec3(0.88, 0.30, 1.42);
		tail_color = vec3(0.16, 0.030, 0.48);
		lavender_color = vec3(1.28, 0.80, 1.82);
		rose_color = vec3(1.52, 0.40, 1.28);
		cyan_color = vec3(0.42, 1.12, 1.72);
		deep_refraction_color = vec3(0.16, 0.070, 0.46);
		pulse_color = vec3(0.56, 1.38, 1.95);
	} else {
		head_color = vec3(0.045, 0.35, 1.00);
		tail_color = vec3(0.006, 0.045, 0.30);
		lavender_color = vec3(0.48, 0.88, 1.50);
		rose_color = vec3(0.16, 0.58, 1.25);
		cyan_color = vec3(0.35, 1.12, 1.72);
		deep_refraction_color = vec3(0.015, 0.11, 0.40);
		pulse_color = vec3(0.72, 1.46, 2.05);
	}

	// Slowly drifting, nested noise creates a continuous current through the
	// membrane. It changes direction and width instead of appearing as stripes.
	vec2 flow_uv = vec2(
		along * 5.2 - time * 0.56,
		across * 3.2 + sin(along * 4.7 - time * 0.42) * 0.36
	);
	float flow_a = fbm2(flow_uv);
	float flow_b = fbm2(flow_uv * 1.72 + vec2(-time * 0.21, time * 0.16));
	float flow_c = fbm2(flow_uv * 2.55 + vec2(time * 0.14, -time * 0.19));
	float warp = (flow_a - 0.5) * 4.2 + (flow_b - 0.5) * 2.2;
	float current_phase = signed_side * 5.6 - along * 2.65
		+ sin(along * 6.8 - time * 0.48) * 0.72
		+ warp;
	float current_wave = 0.5 + 0.5 * sin(current_phase);
	float broad_current = smoothstep(0.38, 0.84, current_wave)
		* smoothstep(0.28, 0.58, flow_b * 0.70 + flow_c * 0.30);
	float diffuse_current = smoothstep(0.30, 0.78, flow_a * 0.62 + flow_b * 0.38);
	float liquid_variation = 0.68 + 0.32 * smoothstep(0.24, 0.78, flow_c);

	// The membrane is darker at its rolled edges and fuller through the centre.
	// Directional highlights create a soft raised surface without hard outlines.
	vec3 base_color = mix(head_color, tail_color, smoothstep(0.08, 0.99, along));
	float cross_section_light = 0.52 + depth * 0.34 + diffuse * 0.22;
	vec3 body_color = mix(deep_refraction_color, base_color, 0.46 + depth * 0.44);
	body_color *= cross_section_light;

	vec3 gradient_hue = max(authored_line_color.rgb, vec3(0.0));
	float gradient_peak = max(max(gradient_hue.r, gradient_hue.g), gradient_hue.b);
	gradient_hue /= max(gradient_peak, 0.001);
	body_color *= mix(vec3(1.0), gradient_hue, 0.16);
	body_color += deep_refraction_color * edge_fresnel * 0.62;

	// Internal currents are broad and semi-transparent, like energy suspended
	// inside a luminous fluid. Their palette shifts continuously along the flow.
	float color_shift = 0.5 + 0.5 * sin(current_phase * 0.48 + flow_c * 3.0);
	vec3 current_color = mix(lavender_color, cyan_color, smoothstep(0.58, 0.92, color_shift));
	current_color = mix(current_color, rose_color, smoothstep(0.70, 0.98, flow_b) * 0.40);
	float current_volume = (
		broad_current * 0.60
		+ diffuse_current * 0.22
		+ exp(-pow((signed_side + 0.06 + 0.11 * sin(along * 5.0 - time * 0.36)) / 0.34, 2.0)) * 0.16
	) * liquid_variation;
	current_volume *= 0.58 + depth * 0.42;
	body_color = mix(body_color, current_color, clamp(current_volume * 0.54, 0.0, 0.56));
	body_color += current_color * current_volume * (0.31 + surface_flow_strength * 0.48);

	// A wide curved reflection runs along the near-facing surface; a smaller,
	// brighter glint catches the upper bevel as the trail bends through space.
	float reflected_band_position = -0.30
		+ 0.105 * sin(along * 6.2 - time * 0.48)
		+ (flow_a - 0.5) * 0.12;
	float broad_reflection = exp(-pow((signed_side - reflected_band_position) / 0.20, 2.0))
		* (0.20 + diffuse_current * 0.38);
	float fine_reflection = exp(-pow((signed_side + 0.69 + 0.045 * sin(along * 8.0 - time * 0.62)) / 0.050, 2.0))
		* smoothstep(0.16, 0.58, flow_b);
	float edge_glint = edge_reflection * (0.20 + specular_wide * 0.34 + specular_tight * 0.52)
		* (0.70 + 0.30 * sin(along * 8.0 - time * 0.72 + flow_c * 2.0));
	body_color += lavender_color * broad_reflection * 0.36;
	body_color += cyan_color * fine_reflection * 0.27;
	body_color += lavender_color * edge_glint * 0.46;
	body_color += cyan_color * (specular_wide * 0.16 + specular_tight * 0.34);

	// Keep the orb-side of the ribbon bright and saturated, then let its energy
	// disperse gradually into a cooler, translucent tail.
	// Keep the full ribbon present until its actual tapered end. Only the
	// final portion feathers into transparency, avoiding a prematurely cut tip.
	float tail_fade = 1.0 - smoothstep(0.82, 1.0, along);
	float head_bloom = 1.0 + (1.0 - smoothstep(0.0, 0.30, along)) * 0.18;
	body_color *= head_bloom;
	body_color = mix(body_color, combo_tint, combo_energy * (0.08 + broad_current * 0.12));
	body_color += combo_tint * combo_energy * broad_current * 0.18;

	// Existing pulses remain part of the same volume and travel through the
	// liquid current rather than appearing as a separate graphic overlay.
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
	body_color += pulse_color * pulse_total * (0.14 + broad_current * 0.12);

	// Translucency is strongest through the body and softly rolled at the edges.
	// This makes the background subtly influence the trail while retaining a
	// readable core of luminous material at normal gameplay size.
	float membrane_alpha = 0.16 + depth * 0.27
		+ broad_current * 0.055 + edge_glint * 0.060;
	membrane_alpha *= edge_fade * tail_fade;
	float authored_opacity = clamp(authored_line_color.a / 0.46, 0.0, 1.0);
	membrane_alpha *= mix(0.82, 1.0, authored_opacity);
	membrane_alpha += (pulse_front * 0.050 + boost_front * 0.060 + landing_front * 0.055)
		* tail_fade * edge_fade;
	membrane_alpha = clamp(membrane_alpha * fragment_alpha_boost, 0.0, 0.86);

	// Subtle inner volume glow is strongest around the wide current, not the
	// outer silhouette; this gives the trail depth without making it heavier.
	body_color += current_color * broad_current * depth * 0.12;
	COLOR = vec4(body_color, membrane_alpha);
}
