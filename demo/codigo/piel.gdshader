shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Piel: la luz "envuelve" la forma y se pone rojiza donde la sombra empieza,
// como cuando la luz atraviesa un poco la piel. Barato y funciona en web.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform float brillo = 1.0;
uniform vec3 sangre : source_color = vec3(0.85, 0.28, 0.2);

void fragment() {
	vec3 c = texture(textura, UV).rgb * brillo;
	// un poco mas de color en zonas claras para que no se vea gris
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(vec3(l), c, 1.12) * vec3(1.03, 0.99, 0.96);
	ROUGHNESS = 0.58;
	SPECULAR = 0.32;
	RIM = 0.18;
	RIM_TINT = 0.75;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float envuelve = clamp((ndl + 0.35) / 1.35, 0.0, 1.0);
	float borde = clamp(1.0 - abs(ndl - 0.05) * 3.0, 0.0, 1.0);
	vec3 d = vec3(envuelve) + sangre * borde * 0.35;
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(max(dot(NORMAL, h), 0.0), 36.0) * 0.12 * step(0.0, ndl);
	SPECULAR_LIGHT += s * ATTENUATION * LIGHT_COLOR;
}
