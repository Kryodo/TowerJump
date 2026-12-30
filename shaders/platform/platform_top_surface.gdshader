shader_type canvas_item;
render_mode unshaded;

instance uniform float charge_signal = 0.0;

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

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);
	float time = TIME;
	float charge = clamp(charge_signal, 0.0, 1.0);

	vec3 idle_base = vec3(0.13, 0.038, 0.30);
	vec3 active_base = vec3(0.018, 0.16, 0.38);
	vec3 base = mix(idle_base, active_base, charge);
	float edge_shade = 1.0 - smoothstep(0.0, 0.18, min(x, 1.0 - x));
	float face_depth = smoothstep(0.06, 1.0, y);
	vec3 color = base * (1.18 - face_depth * 0.32 - edge_shade * 0.16);

	// A curved reflection creates a readable top plane and a soft bevel-like
	// light transition. It echoes the orb's glossy shell rather than machinery.
	float reflection_center = 0.22 + 0.035 * sin(x * 4.6 - time * 0.32);
	float reflection = exp(-pow((y - reflection_center) / 0.15, 2.0))
		* smoothstep(0.035, 0.20, x)
		* (1.0 - smoothstep(0.80, 0.97, x));
	float crest = exp(-pow((y - 0.085) / 0.055, 2.0))
		* smoothstep(0.02, 0.13, x)
		* (1.0 - smoothstep(0.88, 0.99, x));
	float soft_glint = exp(-pow((x - 0.22) / 0.18, 2.0)
		- pow((y - 0.24) / 0.17, 2.0));
	float flowing_light = 0.94 + 0.06 * noise2(vec2(x * 6.0 - time * 0.16, y * 3.2));
	vec3 light = mix(vec3(0.80, 0.48, 1.42), vec3(0.34, 1.18, 1.80), charge);
	color += light * (reflection * 0.22 + crest * 0.30 + soft_glint * 0.11) * flowing_light;
	COLOR = vec4(color, 1.0);
}
