shader_type canvas_item;
render_mode blend_add;

instance uniform float approach_charge = 0.0;
instance uniform float activated = 0.0;
instance uniform float landing_confirm = 0.0;

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);
	float charge = clamp(approach_charge, 0.0, 1.0);
	float active = clamp(activated, 0.0, 1.0);
	float confirm = clamp(landing_confirm, 0.0, 1.0);

	// The bloom shares the edge's live state: violet at rest, cyan as it
	// charges, and briefly white on contact.
	float halo = exp(-pow((y - 0.38) / 0.46, 2.0));
	vec3 violet = vec3(0.42, 0.12, 1.0);
	vec3 cyan = vec3(0.05, 0.72, 1.0);
	vec3 energy = mix(violet, cyan, clamp(charge * 0.78 + active * 0.92, 0.0, 1.0));
	energy = mix(energy, vec3(1.0, 1.15, 1.5), confirm);
	float intensity = halo * (0.25 + charge * 0.08 + active * 0.10 + confirm * 0.12);
	COLOR = vec4(energy * intensity, 1.0);
}
