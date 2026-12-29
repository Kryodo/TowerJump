shader_type canvas_item;

instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	float pulse = clamp(landing_pulse, 0.0, 1.0);
	float wave = exp(-pow((UV.y - 0.76) / 0.22, 2.0));
	vec3 landing_tint = vec3(0.15, 0.20, 0.42) * wave * pulse;
	texel.rgb += landing_tint * texel.a;
	COLOR = texel;
}
