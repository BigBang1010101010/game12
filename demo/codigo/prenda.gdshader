shader_type spatial;
render_mode cull_disabled;
// Prenda: textura propia (o tenida), arrugas del relieve y encima los hilos del tejido.
uniform sampler2D tela : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tejido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float tenir = 1.0;
uniform float lavado = 0.0;     // quita manchas grandes de la foto y deja solo la trama
uniform sampler2D pliegues : filter_linear_mipmap, repeat_enable;   // xy = relieve, z = alto
uniform float arrugas = 0.0;
uniform float hilos = 24.0;
uniform float trama = 0.2;      // que tanto se nota el tejido
uniform float rugosidad = 0.88;
uniform float pelusa = 0.3;
instance uniform float corte = 9.0;
varying float alto;
// La version web calcula en sRGB: el tinte se mezcla en lineal y al final se regresa. Sin esto el rojo salia rosa
// y el azul, celeste.
vec3 lin(vec3 c, bool s) { return s ? c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878) : c; }
vec3 fuera(vec3 c, bool s) { return s ? pow(max(c, vec3(0.0)), vec3(0.4545)) : c; }
void vertex() {
	alto = UV2.y;
	// la parte del pantalon que queda bajo un sueter se mete para que no asome
	VERTEX -= NORMAL * 0.024 * smoothstep(corte + 0.005, corte + 0.035, UV2.y);
}
void fragment() {
	if (alto > corte + 0.045) { discard; }   // ya tapado por la prenda de arriba
	bool s = OUTPUT_IS_SRGB;
	vec4 c = texture(tela, UV);
	c.rgb = lin(c.rgb, s);
	vec3 ti = lin(tinte, s);
	if (lavado > 0.0) {
		vec3 local = lin(textureLod(tela, UV, 4.5).rgb, s);
		vec3 medio = lin(textureLod(tela, vec2(0.5), 12.0).rgb, s);
		c.rgb = mix(c.rgb, c.rgb / max(local, vec3(0.03)) * medio, lavado);
	}
	vec3 a = mix(c.rgb, c.rgb * mix(vec3(dot(ti, vec3(0.3, 0.59, 0.11))), ti, 0.86) * 1.75, tenir);
	vec3 n = texture(relieve, UV).rgb;
	if (arrugas > 0.0) {
		vec3 q = texture(pliegues, UV * 2.6).rgb;
		n.xy += (q.xy - 0.5) * arrugas;
		a *= mix(1.0, 0.74 + q.z * 0.5, min(arrugas * 0.8, 0.40));
	}
	if (hilos > 0.0) {
		vec4 t = texture(tejido, UV * hilos);
		a *= 1.0 - trama * 0.5 + t.a * trama;
		n.xy += (t.xy - 0.5) * 0.45;
	}
	// ni la tela mas blanca refleja todo: con sol de frente se quemaba y se perdian los pliegues
	a /= 1.0 + max(max(a.r, max(a.g, a.b)) - 0.62, 0.0) * 0.75;
	ALBEDO = fuera(a, s);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.1 * (1.0 - 0.62 * lavado);
	ROUGHNESS = rugosidad;
	SPECULAR = 0.3;
	RIM = pelusa * 0.26;
	RIM_TINT = 0.8;
	if (!FRONT_FACING) { NORMAL = -NORMAL; ALBEDO *= 0.45; }
}
