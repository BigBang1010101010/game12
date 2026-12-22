shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tinte = vec3(1.0);
instance uniform float gorro : instance_index(1) = 0.0;
void fragment() {
	vec4 c = texture(foto, UV);
	ALBEDO = c.rgb * tinte * 0.85;
	ALPHA = c.a * (gorro > 0.0 ? 0.0 : 1.0);
	ROUGHNESS = 0.58;
	SPECULAR = 0.12;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

// Los mechones son laminas: con luz normal cada una brilla por su lado y se ven placas grises.
// Aqui la luz las rodea y el brillo toma el color del pelo.
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.9) / 1.9, 0.0, 1.0);
	d = mix(0.45, d, 0.55);
	DIFFUSE_LIGHT += d * mix(ATTENUATION, sqrt(ATTENUATION), 0.25) * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += ALBEDO * pow(clamp(dot(NORMAL, h), 0.0, 1.0), 18.0) * 0.35 * ATTENUATION * LIGHT_COLOR;
}
