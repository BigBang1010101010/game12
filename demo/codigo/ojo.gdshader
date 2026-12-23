shader_type spatial;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
instance uniform vec2 mirada : instance_index(2) = vec2(0.0);
void fragment() {
	// la cornea refracta: el iris parece mas hondo y sigue a quien mira
	vec2 centro = UV - mirada;
	vec2 p = centro - 0.5;
	float ri = length(p) / 0.23;
	vec3 vt = normalize(vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), max(dot(VIEW, NORMAL), 0.35)));
	vec2 u = centro - vt.xy * vec2(1.0, 1.0) * 0.020 * (1.0 - smoothstep(0.7, 1.05, ri));
	vec3 c = texture(foto, u).rgb;
	// el parpado de arriba siempre le hace sombra al globo
	float som = smoothstep(0.80, 0.52, 1.0 - UV.y > 0.5 ? 1.0 - UV.y : UV.y);
	ALBEDO = c * mix(0.50, 1.0, som) * mix(vec3(1.0), vec3(0.74, 0.70, 0.68), smoothstep(0.95, 1.15, ri));
	ROUGHNESS = 0.45;
	SPECULAR = 0.25;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = 0.12 * smoothstep(0.95, 1.2, ri);
#endif
}

#if CURRENT_RENDERER != RENDERER_FORWARD_PLUS
void light() {
	// el globo es redondo y translucido: la luz lo rodea
	float d = clamp((dot(NORMAL, LIGHT) + 0.45) / 1.45, 0.0, 1.0);
	DIFFUSE_LIGHT += d * mix(ATTENUATION, sqrt(ATTENUATION), 0.35) * LIGHT_COLOR / PI;
}
#endif
