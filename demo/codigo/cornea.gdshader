shader_type spatial;
render_mode blend_add, depth_draw_never, shadows_disabled;
uniform float reflejo = 0.22;
void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.06;
	SPECULAR = 0.35;
	ALPHA = 1.0;
	// una ventana reflejada: sin ella el ojo se ve apagado cuando no le da ninguna luz directa
	vec3 r = reflect(-VIEW, NORMAL);
	vec2 q = r.xy - vec2(-0.30, 0.42);
	float v = smoothstep(0.15, 0.09, abs(q.x)) * smoothstep(0.18, 0.11, abs(q.y)) * step(0.0, r.z);
	EMISSION = vec3(0.95, 0.97, 1.0) * v * reflejo;
}
void light() {
	// destello chico y nitido de cada luz sobre la pelicula de lagrima
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	SPECULAR_LIGHT += (smoothstep(0.9965, 0.9985, nh) * 0.9 + pow(nh, 260.0) * 0.05) * ATTENUATION * LIGHT_COLOR / PI;
}
