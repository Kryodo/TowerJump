shader_type canvas_item;

void fragment() {
	vec2 uv = UV;
	float y = clamp(uv.y, 0.0, 1.0);

	// A shallow dark-violet recess painted into the upper surface.
	vec3 recess_top = vec3(0.19, 0.11, 0.29);
	vec3 recess_mid = vec3(0.105, 0.060, 0.18);
	vec3 recess_bottom = vec3(0.25, 0.15, 0.36);
	vec3 channel = mix(recess_top, recess_mid, smoothstep(0.0, 0.56, y));
	channel = mix(channel, recess_bottom, smoothstep(0.76, 1.0, y));

	// Very restrained upper lip reflection makes the neon feel seated in
	// a shallow inlay, without creating a separate mechanical frame.
	float upper_lip = 1.0 - smoothstep(0.0, 0.24, y);
	float lower_lip = smoothstep(0.78, 1.0, y);
	channel += vec3(0.22, 0.14, 0.32) * upper_lip * 0.30;
	channel += vec3(0.10, 0.06, 0.17) * lower_lip * 0.18;

	COLOR = vec4(channel, 1.0);
}
