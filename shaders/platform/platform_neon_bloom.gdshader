shader_type canvas_item;
render_mode blend_add;

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);

	// Diffuse violet bloom under the neon core, spilling gently into the
	// top surface. The crisp edge itself remains on the original shader.
	float halo = exp(-pow((y - 0.36) / 0.43, 2.0));
	vec3 violet = vec3(0.42, 0.12, 1.0);
	float intensity = halo * 0.24;
	COLOR = vec4(violet * intensity, 1.0);
}
