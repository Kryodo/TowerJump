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
	float charge = clamp(charge_signal, 0.0, 1.0);
	float time = TIME;

	vec3 idle_base = vec3(0.17, 0.055, 0.36);
	vec3 active_base = vec3(0.025, 0.19, 0.43);
	vec3 base = mix(idle_base, active_base, charge);
	float edge_shade = 1.0 - smoothstep(0.0, 0.20, min(x, 1.0 - x));
	float depth = smoothstep(0.05, 1.0, y);
	vec3 color = base * (1.12 - depth * 0.38 - edge_shade * 0.20);

	float reflection_center = 0.24 + 0.04 * sin(x * 5.0 - time * 0.35);
	float reflection = exp(-pow((y - reflection_center) / 0.20, 2.0))
		* smoothstep(0.03, 0.20, x)
		* (1.0 - smoothstep(0.76, 0.97, x));
	float soft_glint = exp(-pow((x - 0.24) / 0.21, 2.0)
		- pow((y - 0.25) / 0.24, 2.0));
	float flowing_light = 0.92 + 0.08 * noise2(vec2(x * 7.0 - time * 0.18, y * 3.0));
	vec3 light = mix(vec3(0.72, 0.39, 1.30), vec3(0.28, 1.10, 1.70), charge);
	color += light * (reflection * 0.30 + soft_glint * 0.12) * flowing_light;
	COLOR = vec4(color, 1.0);
}
