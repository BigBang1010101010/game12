shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Piel que se cuela la luz: la melanina sale de los padres; por las orillas pasa un rojo tibio
uniform float melanina : hint_range(0.0, 1.0) = 0.4;
uniform vec3 rubor : source_color = vec3(1.0, 0.35, 0.25);
uniform float traslucido = 0.6;
uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform bool con_textura = false;
uniform float claro = 0.0;
vec3 tono(float m) {
	vec3 a = vec3(0.98, 0.80, 0.70), b = vec3(0.80, 0.56, 0.40), c = vec3(0.42, 0.26, 0.17), e = vec3(0.24, 0.14, 0.09);
	return m < 0.35 ? mix(a, b, m / 0.35) : (m < 0.7 ? mix(b, c, (m - 0.35) / 0.35) : mix(c, e, (m - 0.7) / 0.3));
}
void fragment() {
	vec3 base = tono(melanina);
	if (con_textura) {
		vec3 t = texture(textura, UV).rgb;
		float l = dot(t, vec3(0.3, 0.59, 0.11));
		base = mix(base * (t / max(l, 0.05)) * 0.55, base, 0.55) * (0.6 + 0.6 * l);
	}
	ALBEDO = base;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = rubor * base * rim * traslucido * (1.0 - melanina * 0.6) + vec3(claro);
}
