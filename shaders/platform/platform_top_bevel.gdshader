shader_type canvas_item;

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);
	float x = clamp(UV.x, 0.0, 1.0);

	// A clearly readable soft chamfer: light along the upper-facing plane,
	// violet through the middle and a gentle dark falloff into the side body.
	vec3 upper_light = vec3(0.43, 0.29, 0.64);
	vec3 bevel_mid = vec3(0.25, 0.14, 0.39);
	float light_band = 1.0 - smoothstep(0.02, 0.48, y);
	float lower_fade = smoothstep(0.50, 1.0, y);
	float side_softness = 0.90 + 0.10 * sin(x * 3.14159);
	vec3 bevel = mix(bevel_mid, upper_light, light_band * 0.72);
	bevel *= 1.0 - lower_fade * 0.36;
	float alpha = clamp((light_band * 0.42 + 0.22) * side_softness, 0.0, 0.60);
	COLOR = vec4(bevel, alpha);
}
