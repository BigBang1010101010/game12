shader_type spatial;
render_mode blend_add, depth_draw_never, shadows_disabled;
void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.06;
	SPECULAR = 0.35;
	ALPHA = 1.0;
}
void light() {
	// destello chico y nitido de cada luz sobre la pelicula de lagrima
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	SPECULAR_LIGHT += (smoothstep(0.9965, 0.9985, nh) * 0.9 + pow(nh, 260.0) * 0.05) * ATTENUATION * LIGHT_COLOR / PI;
}
