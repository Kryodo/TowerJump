shader_type canvas_item;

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
	float along = clamp(UV.x, 0.0, 1.0);
	float across = clamp(UV.y, 0.0, 1.0);
	float time = TIME * flow_speed * (1.0 + combo_energy * 0.35);

	// Broad, slow cloud currents replace the old thin plasma filaments.
	vec2 field_uv = vec2(along * 4.2 - time * 0.48,
		across * 2.1 + sin(along * 4.0 - time * 0.28) * 0.32);
	float cloud = fbm2(field_uv);
	float soft_cloud = smoothstep(0.22, 0.82, cloud);
	float secondary_cloud = fbm2(field_uv * 1.55 + vec2(-time * 0.18, time * 0.12));
	float current = 0.5 + 0.5 * sin(along * 6.2 - time * 1.35
		+ sin(along * 2.8 + time * 0.32));
	float center_sheen = exp(-pow((across - (0.50 + 0.10 * sin(along * 3.5 - time * 0.32))) / 0.26, 2.0));
	float soft_membrane = smoothstep(0.0, 0.12, across)
		* (1.0 - smoothstep(0.88, 1.0, across));

	vec3 head_color;
	vec3 tail_color;
	vec3 light_color;
	vec3 pulse_color;
	if (palette_mode == 1) {
		// Blend from cool energy at the orb into a richer violet tail.
		// The broad cloud highlights add the soft lavender/pink enamel-like light.
		head_color = vec3(0.06, 0.47, 1.08);
		tail_color = vec3(0.30, 0.055, 0.62);
		light_color = vec3(1.05, 0.52, 1.62);
		pulse_color = vec3(1.70, 0.93, 2.25);
	} else {
		head_color = vec3(0.035, 0.34, 0.96);
		tail_color = vec3(0.006, 0.045, 0.30);
		light_color = vec3(0.30, 1.00, 1.60);
		pulse_color = vec3(0.70, 1.42, 2.00);
	}

	vec3 base_color = mix(head_color, tail_color, smoothstep(0.10, 0.98, along));
	float cloud_light = clamp(soft_cloud * 0.28 + secondary_cloud * 0.16
		+ center_sheen * surface_flow_strength + current * 0.08, 0.0, 0.62);
	vec3 body_color = mix(base_color, light_color, cloud_light);
	body_color += light_color * center_sheen * soft_cloud * 0.13;
	body_color = mix(body_color, combo_tint, combo_energy * (0.10 + current * 0.11));

	float pulse_gate = step(0.0, pulse_progress);
	float pulse_front = exp(-pow((along - pulse_progress) / 0.075, 2.0))
		* pulse_strength * pulse_gate;
	float boost_gate = step(0.0, jump_boost_progress);
	float boost_front = exp(-pow((along - jump_boost_progress) / 0.09, 2.0))
		* jump_boost_strength * boost_gate;
	float landing_gate = step(0.0, landing_kick_progress);
	float landing_front = exp(-pow((along - landing_kick_progress) / 0.085, 2.0))
		* landing_kick_strength * landing_gate;
	float wake = (1.0 - smoothstep(0.0, 0.24,
		max(along - landing_kick_progress, 0.0))) * landing_gate * landing_kick_strength;
	body_color = mix(body_color, pulse_color, clamp(pulse_front * 0.22
		+ boost_front * 0.36 + landing_front * 0.30, 0.0, 0.72));
	body_color += pulse_color * (pulse_front * 0.12 + boost_front * 0.16
		+ landing_front * 0.12 + wake * 0.07);

	// One rounded membrane with a soft tail fade; the aura underneath provides
	// the bloom, while this surface carries the color and organic internal flow.
	float head_to_tail_alpha = mix(0.62, 0.10, smoothstep(0.04, 0.97, along));
	float tail_fade = 1.0 - smoothstep(0.80, 1.0, along);
	float alpha = head_to_tail_alpha * soft_membrane
		* (0.78 + soft_cloud * 0.18 + secondary_cloud * 0.08)
		* tail_fade;
	alpha += (pulse_front * 0.08 + boost_front * 0.10 + landing_front * 0.08) * tail_fade;
	alpha = clamp(alpha * fragment_alpha_boost, 0.0, 0.92);
	COLOR = vec4(body_color, alpha);
}
