shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Piel: la luz "envuelve" la forma y se pone rojiza donde la sombra empieza, como cuando la luz
// atraviesa un poco la piel. Encima, un mosaico de detalle: poros y pliegues (relieve), manchas
// suaves y pecas (tono) y un brillo grasoso que cambia de lugar. Barato y funciona en web.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detalle : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brillo = 1.0;
uniform vec3 tinte_piel = vec3(1.0);
uniform vec3 tono_nuca = vec3(0.0);
varying float frente;
uniform vec3 tono_cuello = vec3(0.0);   // junto a la cara, el tono exacto de esa cara (zonas.b dice donde)
uniform float poros = 0.55;
uniform float manchas = 1.0;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D zonas : filter_linear_mipmap;
uniform sampler2D tapa : filter_nearest;
uniform bool con_tapa = false;
uniform float arrugas = 0.5;
instance uniform vec4 cuero : source_color = vec4(0.1, 0.07, 0.05, 1.0);
instance uniform float sombra_pelo = 0.0;
instance uniform float sombra_barba = 0.0;
// uniforme deportivo pintado sobre el cuerpo (tools/uniformes.py) y gorra de nadar sobre el cuero cabelludo
uniform sampler2D uniforme : filter_nearest;
uniform bool con_uniforme = false;
instance uniform vec4 uni_a : source_color = vec4(0.5, 0.1, 0.15, 1.0);
instance uniform vec4 uni_b : source_color = vec4(0.05, 0.05, 0.06, 1.0);
instance uniform vec4 gorra : source_color = vec4(0.0);
uniform sampler2D foto_gorra : filter_linear_mipmap;
varying vec2 uni;
varying float oculto;

// La version web calcula en sRGB (OUTPUT_IS_SRGB): aqui todo se hace en lineal y al final se regresa.
// Sin esto, en el telefono el cuello salia naranja y el pelo, negro parejo.
vec3 lin(vec3 c, bool s) { return s ? c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878) : c; }
vec3 fuera(vec3 c, bool s) { return s ? pow(max(c, vec3(0.0)), vec3(0.4545)) : c; }

void vertex() {
	frente = smoothstep(-0.55, 0.45, NORMAL.z);
	// lo que queda debajo de la ropa no se dibuja (UV2 dice que vertice del cuerpo es)
	oculto = con_tapa ? step(0.5, textureLod(tapa, UV2, 0.0).r) : 0.0;
	VERTEX -= NORMAL * 0.010 * oculto;
	uni = vec2(0.0);
	if (con_uniforme) {
		uni = textureLod(uniforme, UV2, 0.0).rg;
		VERTEX += NORMAL * 0.0035 * smoothstep(0.5, 0.6, max(uni.r, uni.g));
	}
	if (gorra.a > 0.5) { VERTEX += NORMAL * 0.008 * smoothstep(0.5, 0.62, textureLod(foto_gorra, UV, 0.0).r); }
}

void fragment() {
	if (oculto > 0.995) { discard; }
	vec3 zo = texture(zonas, UV).rgb;
	bool s = OUTPUT_IS_SRGB;
	vec3 c = lin(texture(textura, UV).rgb, s) * brillo * tinte_piel;
	vec4 d1 = texture(detalle, UV * 7.0);
	vec4 d2 = texture(detalle, UV * 2.3 + vec2(0.37, 0.61));
	// un poco mas de color en zonas claras para que no se vea gris
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 0.94) * vec3(1.0, 0.985, 0.975);
	// manchas: mas rojizo en unas zonas, mas palido en otras; pecas y poros un poco oscuros
	float m = (d2.a - 0.5) * manchas;
	c *= 1.0 + m * 0.12 + (d1.a - 0.5) * 0.10;
	c = mix(c, c * vec3(1.08, 0.9, 0.88), clamp(m * 1.2, 0.0, 0.15));
	// en el cuello, del cuerpo solo queda el dibujo fino: el tono es el de la cara
	float zc = tono_cuello.r > 0.0 ? zo.b : 0.0;
	const vec3 PESO = vec3(0.3, 0.59, 0.11);
	float fino = clamp(dot(lin(texture(textura, UV).rgb, s), PESO) / max(dot(lin(textureLod(textura, UV, 3.5).rgb, s), PESO), 0.012), 0.86, 1.12);
	c = mix(c, fino * mix(tono_nuca, tono_cuello, frente), zc);
	// cuero cabelludo y barba al ras: el color del pelo se transparenta en la piel
	vec2 z = zo.rg;
	vec3 cu = lin(cuero.rgb, s);
	c = mix(c, cu * 0.75 + c * 0.08, clamp(z.r * sombra_pelo, 0.0, 0.95));
	c = mix(c, c * (0.45 + cu * 0.6), z.g * sombra_barba * (0.75 + d1.a * 0.5));
	ALBEDO = fuera(s ? c * 0.94 : c, s);
	vec3 nr = texture(relieve, UV).rgb;
	NORMAL_MAP = vec3((nr.xy - 0.5) * arrugas + (d1.xy - 0.5) * poros + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(clamp(0.5 - m * 0.25 + (0.5 - d1.a) * 0.2, 0.32, 0.75), 0.62, zc);
	SPECULAR = 0.28;
	RIM = 0.22 * (1.0 - zc);
	RIM_TINT = 0.65;
	float ga = 0.0;
	if (gorra.a > 0.5) { float fg = texture(foto_gorra, UV).r; float gn = max(fwidth(fg), 0.001); ga = smoothstep(0.5 - gn, 0.5 + gn, fg); }
	float b = max(uni.r, uni.g);
	float an = max(fwidth(b), 0.001);
	float te = con_uniforme ? smoothstep(0.5 - an, 0.5 + an, b) : 0.0;
	if (te + ga > 0.0) {
		vec3 tela = uni.r > uni.g ? uni_a.rgb : uni_b.rgb;
		float ribete = 1.0 - smoothstep(0.55, 0.57, b);           // costura de la orilla
		tela = mix(tela, tela * 0.55, ribete * 0.8);
		tela = mix(tela, gorra.rgb, ga);
		te = max(te, ga);
		ALBEDO = mix(ALBEDO, tela * (0.94 + d1.a * 0.12), te);
		NORMAL_MAP = mix(NORMAL_MAP, vec3((d1.xy - 0.5) * 0.12 + 0.5, 1.0), te);
		ROUGHNESS = mix(ROUGHNESS, ga > 0.5 ? 0.38 : 0.62, te);
		RIM = mix(RIM, 0.1, te);
	}
}

// Igual que en rostro.gdshader, para que cuello y cara sean la misma piel. En el telefono no hay dispersion bajo la piel: se imita aqui. La luz envuelve la cara, el rojo llega
// mas lejos que el azul en la orilla de la sombra, y el brillo tiene dos capas (poro y grasa).
float ggx(float nh, float a) { float a2 = a * a; float f = (nh * a2 - nh) * nh + 1.0; return a2 / (PI * f * f); }
void light() {
	// en sRGB el sol pesa el triple de lo que debe: se comprime lo que pasa de uno
	float fz = max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) * ATTENUATION / PI;
	vec3 lc = LIGHT_COLOR * (OUTPUT_IS_SRGB && fz > 1.0 ? pow(fz, -0.5455) : 1.0);
	float nl = dot(NORMAL, LIGHT);
	vec3 envuelve = vec3(0.27, 0.15, 0.10);
	vec3 d = clamp((vec3(nl) + envuelve) / (vec3(1.0) + envuelve), 0.0, 1.0);
	d = d * d * (3.0 - 2.0 * d) * 0.35 + d * 0.65;
	vec3 at = pow(vec3(clamp(ATTENUATION, 0.0001, 1.0)), vec3(0.80, 0.97, 1.03)) * step(0.0005, ATTENUATION);
	at = LIGHT_IS_DIRECTIONAL ? at : vec3(ATTENUATION);
	DIFFUSE_LIGHT += d * at * lc / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float vh = clamp(dot(VIEW, h), 0.0, 1.0);
	float f = 0.028 + 0.972 * pow(1.0 - vh, 5.0);
	float r = ROUGHNESS;
	float lob = mix(ggx(nh, r * r), ggx(nh, r * r * 0.42), 0.22);
	float gv = 0.25 / max(0.18, mix(clamp(nl, 0.0, 1.0), 1.0, 0.3) * mix(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.0, 0.3));
	SPECULAR_LIGHT += vec3(lob * f * gv * clamp(nl, 0.0, 1.0)) * ATTENUATION * lc * SPECULAR_AMOUNT * 1.0;
}
