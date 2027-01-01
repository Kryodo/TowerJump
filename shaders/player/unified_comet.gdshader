shader_type canvas_item;

// A single, light purple arcade ribbon. Broad colour planes and one soft
// travelling sheen keep it expressive without a layered gel or glass look.
uniform int palette_mode = 0;
uniform float fragment_alpha_boost = 1.0;
uniform float flow_speed = 0.9;
uniform float surface_flow_strength : hint_range(0.0, 0.5) = 0.12;
uniform float pulse_progress = -1.0;
uniform float pulse_strength = 0.0;
uniform float jump_boost_progress = -1.0;
uniform float jump_boost_strength = 0.0;
uniform float landing_kick_progress = 0.0;
uniform float landing_kick_strength = 0.0;
uniform float combo_energy = 0.0;
uniform vec3 combo_tint = vec3(0.24, 1.02, 1.42);

void fragment() {
	vec4 authored_line_color = COLOR;
	float along = clamp(UV.x, 0.0, 1.0);
	float across = clamp(UV.y, 0.0, 1.0);
	float signed_side = across * 2.0 - 1.0;
	float side = abs(signed_side);
	float time = TIME * flow_speed * (1.0 + combo_energy * 0.35);

	// Rounded cross-section: a soft silhouette with a slightly shaded edge.
	float depth = sqrt(max(1.0 - signed_side * signed_side, 0.0));
	float side_shadow = smoothstep(0.54, 1.0, side);

	vec3 head_color;
	vec3 tail_color;
	vec3 light_color;
	vec3 shadow_color;
	vec3 pulse_color;
	if (palette_mode == 1) {
		head_color = vec3(0.68, 0.22, 1.12);
		tail_color = vec3(0.12, 0.018, 0.38);
		light_color = vec3(1.12, 0.55, 1.50);
		shadow_color = vec3(0.055, 0.012, 0.22);
		pulse_color = vec3(0.34, 1.12, 1.72);
	} else {
		head_color = vec3(0.05, 0.40, 1.08);
		tail_color = vec3(0.006, 0.055, 0.34);
		light_color = vec3(0.35, 1.08, 1.62);
		shadow_color = vec3(0.012, 0.075, 0.30);
		pulse_color = vec3(0.72, 1.48, 2.05);
	}

	vec3 travel_color = mix(head_color, tail_color, smoothstep(0.08, 0.98, along));
	vec3 body_color = mix(shadow_color, travel_color, 0.86);
	body_color *= mix(0.60, 1.0, depth);
	body_color = mix(body_color, shadow_color, side_shadow * 0.18);

	// One broad highlight drifts through the ribbon. It defines its volume
	// without splitting it into competing stripes or noisy surface patterns.
	float center_sheen = exp(-pow((
		signed_side - 0.10 * sin(along * 4.8 - time * 0.42)
	) / 0.43, 2.0));
	float sheen_motion = 0.88 + 0.12 * sin(along * 5.2 - time * 0.64);
	float sheen_strength = center_sheen * sheen_motion * surface_flow_strength;
	body_color = mix(body_color, light_color, clamp(sheen_strength, 0.0, 0.28));
	body_color += light_color * center_sheen * 0.035;

	// A restrained shoulder tint helps the ribbon roll in space, not read as
	// a flat gradient or a hard tubular outline.
	float shoulder_sheen = exp(-pow((side - 0.78) / 0.22, 2.0));
	body_color += light_color * shoulder_sheen * 0.035;

	body_color = mix(body_color, combo_tint, combo_energy * 0.12);
	body_color += combo_tint * center_sheen * combo_energy * 0.035;

	float pulse_gate = step(0.0, pulse_progress);
	float pulse_front = exp(-pow((along - pulse_progress) / 0.075, 2.0))
		* pulse_strength * pulse_gate;
	float boost_gate = step(0.0, jump_boost_progress);
	float boost_front = exp(-pow((along - jump_boost_progress) / 0.09, 2.0))
		* jump_boost_strength * boost_gate;
	float landing_gate = step(0.0, landing_kick_progress);
	float landing_front = exp(-pow((along - landing_kick_progress) / 0.085, 2.0))
		* landing_kick_strength * landing_gate;
	float wake = (1.0 - smoothstep(
		0.0,
		0.24,
		max(along - landing_kick_progress, 0.0)
	)) * landing_gate * landing_kick_strength;

	body_color = mix(
		body_color,
		pulse_color,
		clamp(pulse_front * 0.22 + boost_front * 0.36 + landing_front * 0.30, 0.0, 0.72)
	);
	body_color += pulse_color * (
		pulse_front * 0.12 + boost_front * 0.16 + landing_front * 0.12 + wake * 0.07
	);

	float soft_membrane = smoothstep(0.0, 0.15, across)
		* (1.0 - smoothstep(0.85, 1.0, across));
	float head_to_tail_alpha = mix(0.70, 0.12, smoothstep(0.04, 0.96, along));
	float tail_fade = 1.0 - smoothstep(0.80, 1.0, along);
	float authored_opacity = clamp(authored_line_color.a / 0.46, 0.0, 1.0);
	float alpha = head_to_tail_alpha * soft_membrane * tail_fade
		* mix(0.82, 1.0, authored_opacity);
	alpha += (pulse_front * 0.08 + boost_front * 0.10 + landing_front * 0.08)
		* tail_fade * soft_membrane;
	alpha = clamp(alpha * fragment_alpha_boost, 0.0, 0.88);

	COLOR = vec4(body_color, alpha);
}