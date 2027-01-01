shader_type canvas_item;

// Simple purple arcade energy trail.
// One continuous, mostly opaque purple ribbon, with broad enamel shading,
// subtle internal flow, rounded depth and a restrained painted highlight.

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
	float time = TIME * flow_speed * (1.0 + combo_energy * 0.35);

	// A rounded, symmetrical cross-section keeps the trail airy but dimensional.
	float depth = sqrt(max(1.0 - signed_side * signed_side, 0.0));
	float body_light = 0.54 + depth * 0.46;
	float edge_shadow = 1.0 - smoothstep(0.24, 0.78, depth);
	float shoulder_shadow = smoothstep(0.48, 0.94, side);

	// One broad liquid field drifts along the ribbon. It creates a soft central
	// current rather than several competing stripes or separate filaments.
	vec2 field_uv = vec2(
		along * 4.2 - time * 0.48,
		signed_side * 2.1 + sin(along * 4.0 - time * 0.28) * 0.32
	);
	float cloud = fbm2(field_uv);
	float soft_cloud = smoothstep(0.22, 0.82, cloud);
	float secondary_cloud = fbm2(field_uv * 1.55 + vec2(-time * 0.18, time * 0.12));
	float current = 0.5 + 0.5 * sin(
		along * 6.2 - time * 1.35 + sin(along * 2.8 + time * 0.32)
	);
	float center_sheen = exp(-pow((
		signed_side - 0.025 * sin(along * 3.0 - time * 0.24)
	) / 0.48, 2.0));

	vec3 head_color;
	vec3 tail_color;
	vec3 light_color;
	vec3 shadow_color;
	vec3 pulse_color;
	if (palette_mode == 1) {
		// The purple current grows directly from the orb and deepens to indigo.
		head_color = vec3(0.48, 0.18, 0.82);
		tail_color = vec3(0.13, 0.028, 0.32);
		light_color = vec3(0.70, 0.46, 0.94);
		shadow_color = vec3(0.045, 0.010, 0.15);
		pulse_color = vec3(0.38, 0.66, 0.94);
	} else {
		head_color = vec3(0.045, 0.30, 0.82);
		tail_color = vec3(0.008, 0.045, 0.27);
		light_color = vec3(0.26, 0.76, 1.10);
		shadow_color = vec3(0.012, 0.055, 0.24);
		pulse_color = vec3(0.62, 1.18, 1.62);
	}

	vec3 base_color = mix(head_color, tail_color, smoothstep(0.10, 0.98, along));
	// A firm shaded body with two matching darker shoulders gives the ribbon
	// the same bevelled, clay-like material language as the platforms.
	vec3 body_color = mix(shadow_color, base_color, 0.93);
	body_color *= body_light;
	body_color = mix(body_color, shadow_color, edge_shadow * 0.30);
	body_color = mix(body_color, shadow_color, shoulder_shadow * 0.22);

	// Use a broad, restrained light plane, with noise only modulating the
	// pigment subtly so the trail reads as a solid painted energy stroke.
	float cloud_light = clamp(
		soft_cloud * 0.075
		+ secondary_cloud * 0.025
		+ center_sheen * 0.19
		+ current * 0.018,
		0.0,
		0.27
	);
	body_color = mix(body_color, light_color, cloud_light);
	body_color += light_color * center_sheen * 0.025;

	// A restrained, symmetrical shoulder sheen adds depth without outlining
	// the whole trail or making it read like a hard glass tube.
	float shoulder_sheen = exp(-pow((side - 0.78) / 0.14, 2.0));
	float sheen_motion = 0.72 + 0.28 * sin(along * 6.8 - time * 0.62 + cloud * 2.0);
	body_color += light_color * shoulder_sheen * sheen_motion * 0.012;

	body_color = mix(body_color, combo_tint, combo_energy * (0.06 + current * 0.065));
	body_color += combo_tint * combo_energy * center_sheen * 0.025;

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
		clamp(pulse_front * 0.16 + boost_front * 0.26 + landing_front * 0.22, 0.0, 0.58)
	);
	body_color += pulse_color * (
		pulse_front * 0.075 + boost_front * 0.10 + landing_front * 0.075 + wake * 0.045
	);

	// Soft opacity across the rounded body and a gradual fade into its existing
	// zero-width tip. The authored gradient still provides the orb-side bloom.
	float soft_membrane = smoothstep(0.0, 0.055, across)
		* (1.0 - smoothstep(0.945, 1.0, across));
	// Keep the material solid across almost the whole body; only the very end
	// uses the geometry and shader feather to dissolve into the zero point.
	float head_to_tail_alpha = mix(0.99, 0.94, smoothstep(0.04, 0.97, along));
	float tail_fade = 1.0 - smoothstep(0.82, 1.0, along);
	float authored_opacity = clamp(authored_line_color.a / 0.46, 0.0, 1.0);
	float alpha = head_to_tail_alpha
		* soft_membrane
		* (0.90 + soft_cloud * 0.08 + secondary_cloud * 0.025)
		* tail_fade
		* mix(0.94, 1.0, authored_opacity);
	alpha += (pulse_front * 0.08 + boost_front * 0.10 + landing_front * 0.08)
		* tail_fade * soft_membrane;
	alpha = clamp(alpha * fragment_alpha_boost, 0.0, 0.995);

	COLOR = vec4(body_color, alpha);
}
