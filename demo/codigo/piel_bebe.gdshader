shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Piel de recien nacido dentro del vientre: la luz la atraviesa donde es delgada (orejas, dedos, parpados),
// se le notan venitas, pliegues y el vernix que la cubre. COLOR.r = que tan delgado es ahi (tools/bebe.py).
uniform float melanina : hint_range(0.0, 1.0) = 0.4;
uniform vec3 rubor : source_color = vec3(1.0, 0.30, 0.18);
uniform float traslucido = 1.0;
uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform bool con_textura = false;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detalle : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float claro = 0.0;
varying float delgado;
varying vec3 pos;
vec3 tono(float m) {
	vec3 a = vec3(0.93, 0.66, 0.55), b = vec3(0.74, 0.47, 0.34), c = vec3(0.40, 0.235, 0.155), e = vec3(0.23, 0.13, 0.085);
	return m < 0.35 ? mix(a, b, m / 0.35) : (m < 0.7 ? mix(b, c, (m - 0.35) / 0.35) : mix(c, e, (m - 0.7) / 0.3));
}
void vertex() {
	delgado = pow(COLOR.r, 2.6);
	pos = VERTEX;
}
void fragment() {
	vec3 base = tono(melanina);
	if (con_textura) {
		vec3 t = texture(textura, UV).rgb;
		float l = dot(t, vec3(0.3, 0.59, 0.11));
		base = mix(base * (t / max(l, 0.05)) * 0.55, base, 0.55) * (0.6 + 0.6 * l);
	}
	// la foto de piel solo aporta variacion: labios, mejillas, parpados
	vec3 f = texture(foto, UV).rgb;
	float fl = dot(f, vec3(0.3, 0.59, 0.11));
	base *= mix(vec3(1.0), f / max(fl, 0.08), 0.75) * (0.62 + 0.62 * fl);
	vec2 q = UV * vec2(3.0, 3.0);
	float n1 = texture(ruido, q * 0.55).r;
	float n2 = texture(ruido, q * 1.9 + 0.3).r;
	// venitas azuladas bajo la piel
	float v = smoothstep(0.035, 0.0, abs(texture(ruido, q * 0.8 + 0.17).r - 0.5)) * (1.0 - melanina * 0.7);
	base = mix(base, base * vec3(0.72, 0.62, 0.86), v * 0.45);
	base = mix(base, base * vec3(1.12, 0.80, 0.76), smoothstep(0.45, 0.8, n1) * 0.7);
	// vernix: una crema blanca que queda en los pliegues
	float ver = smoothstep(0.62, 0.78, n2 * 0.6 + n1 * 0.5) * 0.30;
	base = mix(base, vec3(0.86, 0.78, 0.70), ver);
	vec4 d = texture(detalle, UV * 9.0);
	vec4 d2 = texture(detalle, UV * 3.0 + 0.4);
	ALBEDO = base * (0.92 + d.a * 0.16);
	NORMAL_MAP = vec3((d.xy + d2.xy) * 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.55;
	ROUGHNESS = clamp(0.38 + (n2 - 0.5) * 0.35 + ver * 0.5, 0.2, 0.8);
	SPECULAR = 0.45;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rubor * base * rim * 0.22 * traslucido * (1.0 - melanina * 0.5) + vec3(claro);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float envuelve = clamp((nl + 0.45) / 1.45, 0.0, 1.0);
	vec3 dif = vec3(envuelve * envuelve) + rubor * clamp(1.0 - abs(nl) * 2.2, 0.0, 1.0) * 0.22;
	// luz que entra por atras y sale roja por lo delgado
	float atras = pow(clamp(dot(VIEW, -normalize(LIGHT + NORMAL * 0.35)), 0.0, 1.0), 2.0) * 1.6 + clamp(-nl, 0.0, 1.0) * 0.55;
	dif += rubor * vec3(1.0, 0.55, 0.45) * atras * delgado * 2.0 * traslucido * (1.0 - melanina * 0.55);
	DIFFUSE_LIGHT += 0.62 * dif * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), mix(14.0, 90.0, 1.0 - ROUGHNESS)) * (0.015 + (1.0 - ROUGHNESS) * 0.06) * step(0.0, nl) * ATTENUATION * LIGHT_COLOR;
}
