shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Pelo de cartas. mechones: R brillo de cada hebra, G hondo entre hebras, B azar por hebra, A cobertura.
// COLOR: r azar por mechon, g luz que le llega (capas de adentro mas oscuras), b de la raiz (0) a la punta (1), a nace desvanecido
uniform sampler2D mechones : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 color = vec3(0.03, 0.017, 0.009);
uniform vec3 color_puntas = vec3(0.4, 0.25, 0.1);
uniform float puntas = 0.0;
uniform float mechas = 0.0;
uniform float corte = -9.0;
uniform float coronilla = 1.6;
instance uniform float gorro : instance_index(0) = 0.0;
instance uniform float capucha : instance_index(1) = -9.0;   // con sudadera, el pelo de atras queda dentro de la capucha
varying vec3 tang;
varying float br;
varying vec3 base;
void vertex() {
	float v = COLOR.b;
	VERTEX += vec3(sin(TIME * 1.1 + COLOR.r * 9.0), 0.0, cos(TIME * 0.9 + COLOR.r * 7.0)) * 0.0014 * v * v;
	tang = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
}
varying vec3 bs;
// La version web calcula en sRGB (OUTPUT_IS_SRGB): aqui todo se hace en lineal y al final se regresa.
// Sin esto, en el telefono el cuello salia naranja y el pelo, negro parejo.
vec3 lin(vec3 c, bool s) { return s ? c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878) : c; }
vec3 fuera(vec3 c, bool s) { return s ? pow(max(c, vec3(0.0)), vec3(0.4545)) : c; }
void fragment() {
	vec4 t = texture(mechones, UV, -0.6);
	float v = COLOR.b;
	float a = t.a * mix(1.0, smoothstep(-0.02, 0.22, v), COLOR.a);
	// las puntas y las orillas de lejos no se deben volver transparentes
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	a *= 1.0 + max(0.0, textureQueryLod(mechones, UV).x) * 0.28;
#endif
	float suerte = fract(UV2.y);
	if (UV2.x < corte + (suerte - 0.5) * 0.018 + (t.b - 0.5) * 0.006) { a = 0.0; }
	if (UV2.y >= 1.0 && UV2.x < capucha + (suerte - 0.5) * 0.02) { a = 0.0; }
	if (gorro > 0.5 && UV2.x > coronilla - 0.012) { a = 0.0; }
	ALPHA = clamp(a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(2048.0, 2048.0);
	br = t.r;
	vec3 c = color;
	c = mix(c, color_puntas, puntas * smoothstep(0.35, 0.95, v + (t.b - 0.5) * 0.35));
	c = mix(c, color_puntas, step(1.0 - mechas, fract(suerte * 7.31)) * smoothstep(0.02, 0.25, v) * 0.9);
	// cada mechon y cada hebra varian un poco; la raiz y lo de adentro son mas oscuros
	c *= (0.80 + 0.40 * COLOR.r) * mix(0.50, 1.40, t.r) * mix(0.55, 1.0, smoothstep(0.0, 0.35, v)) * mix(0.55, 1.0, t.g * 1.5);
	c = mix(c, c * vec3(1.10, 0.99, 0.90), (t.b - 0.4) * 0.6);
	base = c;
	bs = fuera(c, OUTPUT_IS_SRGB) * (OUTPUT_IS_SRGB ? 0.34 : 1.0);   // el reflejo del color del pelo: mas fuerte, la nuca salia rubia y de frente negra
	ALBEDO = fuera(c * mix(0.55, 1.0, COLOR.g) * (OUTPUT_IS_SRGB ? 0.80 : 1.0), OUTPUT_IS_SRGB);
	EMISSION = OUTPUT_IS_SRGB ? ALBEDO * 0.40 : vec3(0.0);   // piso de luz: en cuartos con muchas lamparas el pelo se quedaba sin ninguna
	AO = COLOR.g * mix(0.55, 1.0, t.g);
	AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = 0.75;
	SPECULAR = 0.12;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
}
void light() {
	// en sRGB el sol pesa el triple de lo que debe: se comprime lo que pasa de uno
	float fz = max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) * ATTENUATION / PI;
	vec3 lc = LIGHT_COLOR * (OUTPUT_IS_SRGB && fz > 1.0 ? pow(fz, -0.5455) : 1.0);
	float nl = dot(NORMAL, LIGHT);
	vec3 lz = lc * ATTENUATION / PI;
	// en la web la luz directa aclaraba tanto la coronilla que parecia piel: entra mas pareja y mas baja
	DIFFUSE_LIGHT += lz * (OUTPUT_IS_SRGB ? 0.50 * clamp(nl * 0.45 + 0.55, 0.0, 1.0) : clamp(nl * 0.72 + 0.28, 0.0, 1.0));
	// dos reflejos corridos a lo largo de la hebra: uno claro y angosto, otro del color del pelo y ancho
	vec3 h = normalize(LIGHT + VIEW);
	float sh = (br - 0.5) * 0.22;
	vec3 t1 = normalize(tang + NORMAL * (0.10 + sh));
	vec3 t2 = normalize(tang + NORMAL * (-0.12 + sh));
	float d1 = dot(t1, h);
	float d2 = dot(t2, h);
	float s1 = smoothstep(-1.0, 0.0, d1) * pow(sqrt(max(0.0, 1.0 - d1 * d1)), 130.0);
	float s2 = smoothstep(-1.0, 0.0, d2) * pow(sqrt(max(0.0, 1.0 - d2 * d2)), 22.0);
	float ve = clamp(nl * 1.6 + 0.35, 0.0, 1.0) * (0.35 + 0.9 * br);
	// el pelo muy oscuro brilla menos: si no, con luz de fiesta parece liston de metal
	float os = clamp(0.42 + dot(base, vec3(0.3, 0.5, 0.2)) * 14.0, 0.42, 1.0);
	SPECULAR_LIGHT += lz * ve * (vec3(OUTPUT_IS_SRGB ? 0.045 : 0.085) * os * s1 + (bs * 1.5 + vec3(0.012) * os) * s2);
	// a contraluz la orilla se enciende
	SPECULAR_LIGHT += lz * bs * pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 5.0) * 0.9;
}
