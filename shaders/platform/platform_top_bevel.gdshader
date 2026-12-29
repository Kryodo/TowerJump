shader_type canvas_item;

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);
	float x = clamp(UV.x, 0.0, 1.0);

	// Upper-facing bevel: bright on the light-facing edge, then blending
	// smoothly into the violet side. It is part of the silhouette, not a rim.
	vec3 bevel_light = vec3(0.58, 0.40, 0.80);
	vec3 bevel_mid = vec3(0.31, 0.19, 0.49);
	float light_band = 1.0 - smoothstep(0.04, 0.78, y);
	float lower_fade = smoothstep(0.60, 1.0, y);
	float end_shading = 0.88 + 0.12 * sin(x * 3.14159);
	vec3 bevel = mix(bevel_mid, bevel_light, light_band * 0.78);
	bevel *= 1.0 - lower_fade * 0.24;
	float alpha = clamp((0.26 + light_band * 0.34) * end_shading, 0.0, 0.62);
	COLOR = vec4(bevel, alpha);
}
