shader_type spatial;
render_mode cull_disabled;
// El alfa de la textura marca la prenda que se puede tenir; lo demas es el pantalon o la falda.
// Encima, el tejido: hilos en relieve, pelusa en los bordes (luz rasante) y algo de variacion.
uniform sampler2D tela : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tejido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinte : source_color = vec3(0.5);
uniform vec3 pantalon : source_color = vec3(1.0);
uniform float hilos = 26.0;
void fragment() {
	vec4 c = texture(tela, UV);
	vec4 t = texture(tejido, UV * hilos);
	vec4 t2 = texture(tejido, UV * 3.1 + 0.27);
	float g = dot(c.rgb, vec3(0.333));
	// solo lo azulado es pantalon; las letras del pecho conservan su crema
	vec3 p = mix(c.rgb, mix(c.rgb, vec3(g) * 1.25, 0.45) * pantalon * 1.5, smoothstep(0.0, 0.05, c.b - c.r));
	vec3 a = mix(p, c.rgb * tinte * 1.5, c.a);
	a *= 0.92 + t.a * 0.12 + (t2.a - 0.5) * 0.05;
	ALBEDO = a;
	NORMAL_MAP = t.rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.88;
	SPECULAR = 0.22;
	// pelusa: la tela se aclara un poco en los bordes, del color de la prenda
	RIM = 0.35;
	RIM_TINT = 0.85;
	if (!FRONT_FACING) { NORMAL = -NORMAL; ALBEDO *= 0.5; }
}
