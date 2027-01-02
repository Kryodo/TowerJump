shader_type canvas_item;

// Solid toon-arcade flame body. Its silhouette is generated from the sampled
// trail path; this shader supplies broad enamel colour planes and a controlled
// centre current rather than relying on additive glow.

uniform int palette_mode = 1;
uniform float flow_speed = 0.82;
uniform float pulse_progress = -1.0;
uniform float pulse_strength = 0.0;
uniform float jump_boost_progress = -1.0;
uniform float jump_boost_strength = 0.0;
uniform float landing_kick_progress = 0.0;
uniform float landing_kick_strength = 0.0;
uniform float combo_energy = 0.0;
uniform vec3 combo_tint = vec3(0.24, 1.02, 1.42);

void fragment() {
	vec4 authored_color = COLOR;
	float along = clamp(UV.x, 0.0, 1.0);
	float across = clamp(UV.y, 0.0, 1.0);
	float signed_side = across * 2.0 - 1.0;
	float side = abs(signed_side);
	float time = TIME * flow_speed * (1.0 + combo_energy * 0.24);

	vec3 body_head;
	vec3 body_tail;
	vec3 body_mid;
	vec3 body_shadow;
	vec3 body_highlight;
	vec3 accent_cyan;
	vec3 accent_pink;
	vec3 pulse_color;
	if (palette_mode == 1) {
		body_head = vec3(0.42, 0.12, 0.72);
		body_tail = vec3(0.075, 0.010, 0.245);
		body_mid = vec3(0.36, 0.085, 0.62);
		body_shadow = vec3(0.022, 0.003, 0.075);
		body_highlight = vec3(0.94, 0.66, 1.16);
		accent_cyan = vec3(0.10, 0.61, 0.88);
		accent_pink = vec3(0.82, 0.18, 0.58);
		pulse_color = vec3(0.55, 1.10, 1.50);
	} else {
		body_head = vec3(0.045, 0.30, 0.78);
		body_tail = vec3(0.006, 0.045, 0.24);
		body_mid = vec3(0.04, 0.24, 0.60);
		body_shadow = vec3(0.004, 0.018, 0.09);
		body_highlight = vec3(0.48, 0.94, 1.38);
		accent_cyan = vec3(0.14, 0.74, 1.12);
		accent_pink = vec3(0.25, 0.50, 1.02);
		pulse_color = vec3(0.72, 1.38, 1.90);
	}

	// Stronger material volume: deep shaded shoulders and a broad central ridge.
	float depth = sqrt(max(1.0 - signed_side * signed_side, 0.0));
	float edge_shadow = smoothstep(0.52, 1.0, side);
	float travel = smoothstep(0.04, 0.98, along);
	vec3 body = mix(body_head, body_tail, travel);
	body = mix(body_mid, body, 0.78);
	body = mix(body, body_shadow, edge_shadow * 0.32);
	body *= mix(0.76, 1.0, depth);

	// Broad flowing colour accents are embedded in the body, not emitted as light.
	float colour_flow = 0.5 + 0.5 * sin(along * 7.2 - time * 0.62 + signed_side * 1.45);
	float cyan_region = smoothstep(0.68, 0.96, colour_flow) * (1.0 - smoothstep(0.74, 0.98, along));
	float pink_region = smoothstep(0.62, 0.94, 0.5 + 0.5 * sin(along * 5.4 + time * 0.38 - signed_side));
	body = mix(body, accent_cyan, cyan_region * 0.22);
	body = mix(body, accent_pink, pink_region * 0.17);

	// One broad asymmetric highlight rides the surface; a smaller edge plane
	// creates the impression of a curved, substantial energy form.
	float centerline = 0.10 * sin(along * 7.0 - time * 0.54)
		+ 0.045 * sin(along * 13.0 + time * 0.32);
	float central_highlight = exp(-pow((signed_side - centerline) / 0.34, 2.0));
	float highlight_motion = 0.82 + 0.18 * sin(along * 4.5 - time * 0.72);
	body = mix(body, body_highlight, central_highlight * highlight_motion * 0.20);
	float shoulder_plane = exp(-pow((side - 0.78) / 0.20, 2.0));
	body = mix(body, accent_cyan * 0.70 + body_mid * 0.30, shoulder_plane * 0.12);

	body = mix(body, combo_tint, combo_energy * 0.14);
	body += combo_tint * central_highlight * combo_energy * 0.025;

	float pulse_gate = step(0.0, pulse_progress);
	float pulse_front = exp(-pow((along - pulse_progress) / 0.085, 2.0))
		* pulse_strength * pulse_gate;
	float boost_gate = step(0.0, jump_boost_progress);
	float boost_front = exp(-pow((along - jump_boost_progress) / 0.095, 2.0))
		* jump_boost_strength * boost_gate;
	float landing_gate = step(0.0, landing_kick_progress);
	float landing_front = exp(-pow((along - landing_kick_progress) / 0.09, 2.0))
		* landing_kick_strength * landing_gate;
	float wake = (1.0 - smoothstep(
		0.0, 0.25, max(along - landing_kick_progress, 0.0)
	)) * landing_gate * landing_kick_strength;

	body = mix(
		body,
		pulse_color,
		clamp(pulse_front * 0.24 + boost_front * 0.34 + landing_front * 0.32, 0.0, 0.72)
	);
	body += pulse_color * (
		pulse_front * 0.10 + boost_front * 0.13 + landing_front * 0.12 + wake * 0.065
	);

	float silhouette_alpha = mix(1.0, 0.82, smoothstep(0.88, 1.0, side));
	COLOR = vec4(body * authored_color.rgb, authored_color.a * silhouette_alpha);
}
