shader_type spatial;
render_mode cull_disabled;
// El alfa de la textura marca la prenda que se puede tenir; lo demas es el pantalon o la falda
uniform sampler2D tela : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tinte : source_color = vec3(0.5);
uniform vec3 pantalon : source_color = vec3(1.0);
void fragment() {
	vec4 c = texture(tela, UV);
	float g = dot(c.rgb, vec3(0.333));
	// solo lo azulado es pantalon; las letras del pecho conservan su crema
	vec3 p = mix(c.rgb, mix(c.rgb, vec3(g) * 1.25, 0.45) * pantalon * 1.5, smoothstep(0.0, 0.05, c.b - c.r));
	ALBEDO = mix(p, c.rgb * tinte * 1.7, c.a);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	if (!FRONT_FACING) { NORMAL = -NORMAL; ALBEDO *= 0.5; }
}
