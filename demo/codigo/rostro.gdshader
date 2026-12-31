shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;   // por una rendija de la quijada se ve piel, no el fondo
// Rostro de fotografia. Con "mezcla" toma cada zona de la cara del padre o de la madre sobre el peinado elegido.
// Colores en lineal: cada foto se divide entre su propia piel y se multiplica por la piel de esta persona.
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D datos : filter_linear_mipmap_anisotropic; // r brillo, g pelo, b poros
uniform vec3 piel_d = vec3(0.6, 0.33, 0.22);
uniform vec3 cuello_d = vec3(0.5, 0.28, 0.18);
uniform vec3 nuca_d = vec3(0.5, 0.28, 0.18);
varying float frente;
varying float reves;   // cara de adentro: se asoma por las rendijas de la quijada y se ilumina como piel, no como cueva
uniform vec3 piel = vec3(0.6, 0.33, 0.22);
uniform vec3 pelo_d = vec3(0.02);
uniform vec3 pelo = vec3(0.02);
uniform bool es_boca = false;
uniform float calva = 0.0;           // 1 = el pelo va aparte (cabello.gdshader): aqui solo se pinta la raiz
uniform float tenido = 0.0;          // 1 = el pelo lleva otro color que el de la foto
uniform vec3 color_puntas = vec3(0.05);
uniform float puntas = 0.0;
uniform float mechas = 0.0;
uniform float corte = -9.0;
uniform float volumen = 0.0;
uniform vec2 alturas = vec2(1.30, 1.72);
uniform vec3 centro = vec3(0.0, 1.60, 0.0);
uniform bool mezcla = false;
uniform sampler2D regiones : filter_linear_mipmap;
uniform sampler2D foto_p : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D foto_m : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D datos_p : filter_linear_mipmap;
uniform sampler2D datos_m : filter_linear_mipmap;
uniform vec3 piel_p = vec3(0.5);
uniform vec3 piel_m = vec3(0.5);
uniform vec4 zonas = vec4(0.5);
uniform vec4 fuerza_p = vec4(1.0);
uniform vec4 fuerza_m = vec4(1.0);
uniform float bigote_p = 0.0;
// barba tomada de otra foto (misma textura base) y pecas
uniform sampler2D foto_b : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 piel_b = vec3(0.4);
uniform float barba = 0.0;
uniform vec3 pelo_b = vec3(0.02);
uniform float pecas = 0.0;
uniform float barba_propia = 0.0;   // la foto ya trae barba: solo se le marca el pelo
instance uniform vec4 gorra : source_color, instance_index(0) = vec4(0.0);
instance uniform float gorro : instance_index(1) = 0.0;
varying float vpelo;
varying float alto;
varying float giro;

void vertex() {
	vpelo = COLOR.b;
	alto = VERTEX.y;
	giro = atan(VERTEX.x - centro.x, VERTEX.z - centro.z);
	VERTEX += normalize((VERTEX - centro) * vec3(1.0, 0.45, 1.0)) * volumen * COLOR.b;
	frente = smoothstep(-0.55, 0.45, NORMAL.z);
	// la orilla del cuello queda por encima del cuerpo, no revuelta con el
	VERTEX += NORMAL * 0.0026 * smoothstep(0.25, 1.0, COLOR.g);
	// bajo una gorra el pelo se aplasta
	if (gorro > 0.0) {
		VERTEX -= NORMAL * gorro * COLOR.b;
	}
}

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float suave(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(azar(vec2(i, 7.0)), azar(vec2(i + 1.0, 7.0)), f); }

// Pelo por pelo: rayitas que bajan y se abren hacia la mandibula. x = que tanto pelo hay aqui, y = si se alcanza a ver
vec2 pelitos(vec2 u) {
	float abre = 1.0 + (u.y - 0.36) * 1.5;
	vec2 q = vec2((u.x - 0.5) / abre * 760.0, u.y * 105.0);
	float ve = clamp(1.6 - fwidth(q.x) * 1.5, 0.0, 1.0);
	float r = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 w = q * (k == 0 ? 1.0 : 0.73) + float(k) * 31.7;
		w.x += sin(w.y * 1.1 + azar(vec2(floor(w.x), 3.0)) * 6.28) * 0.38;
		float col = floor(w.x);
		float y = w.y + azar(vec2(col, 1.0 + float(k))) * 9.0;
		float z = azar(vec2(col, floor(y)));
		float f = fract(y);
		r = max(r, (1.0 - abs(fract(w.x) * 2.0 - 1.0)) * smoothstep(0.0, 0.25, f) * (1.0 - smoothstep(0.65, 1.0, f)) * step(0.22, z) * (0.55 + 0.45 * z));
	}
	return vec2(r, ve);
}

// La orilla del pelo: hebras finas que nacen en la frente y se peinan hacia arriba y hacia atras. x = hebra, y = si se ve
vec2 raicitas(vec2 u) {
	float l = u.x - 0.5;
	vec2 q = vec2(l * 1250.0 + sign(l) * (u.y - 0.12) * 240.0 * smoothstep(0.05, 0.25, abs(l)), u.y * 78.0);
	float ve = clamp(1.7 - fwidth(q.x) * 1.4, 0.0, 1.0);
	float r = 0.0;
	for (int k = 0; k < 3; k++) {
		vec2 w = q * (k == 0 ? 1.0 : (k == 1 ? 0.71 : 1.37)) + float(k) * 17.3;
		float g = azar(vec2(floor(w.x / 9.0), 5.0 + float(k)));
		w.x += (g - 0.5) * w.y * 2.2 + sin(w.y * 0.9 + g * 6.28) * 0.5;
		float col = floor(w.x);
		float y = w.y + azar(vec2(col, 2.0 + float(k))) * 7.0;
		float z = azar(vec2(col, floor(y) + 3.0));
		float f = fract(y);
		r = max(r, (1.0 - abs(fract(w.x) * 2.0 - 1.0)) * smoothstep(0.0, 0.35, f) * (1.0 - smoothstep(0.55, 1.0, f)) * (0.35 + 0.65 * z));
	}
	return vec2(r, ve);
}

// La version web calcula en sRGB (OUTPUT_IS_SRGB): aqui todo se hace en lineal y al final se regresa.
// Sin esto, en el telefono el cuello salia naranja y el pelo, negro parejo.
vec3 lin(vec3 c, bool s) { return s ? c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878) : c; }
vec3 fuera(vec3 c, bool s) { return s ? pow(max(c, vec3(0.0)), vec3(0.4545)) : c; }

void fragment() {
	// el cuello termina sobre el del cuerpo, que ya es del mismo tono: basta un corte limpio
	if (!es_boca && vpelo < 0.5 && COLOR.g > 0.16 + 0.03 * azar(floor(FRAGCOORD.xy))) { discard; }
	bool s = OUTPUT_IS_SRGB;
	vec3 f = lin(texture(foto, UV).rgb, s);
	vec4 d = texture(datos, UV);
	float h = es_boca ? 0.0 : max(d.g, smoothstep(0.60, 0.95, vpelo) * tenido);   // los rayitos rubios de la foto tambien son pelo
	if (calva > 0.5 && !es_boca) {
		// linea del pelo: de la piel a la raiz se pasa pelito por pelito, no con una mancha
		float ancha = textureLod(datos, UV, 3.6).g;
		float cerca = textureLod(datos, UV, 1.6).g;
		vec2 pr = raicitas(UV);
		// los primeros pelitos salen un poco antes de donde empiezan los mechones
		float o = smoothstep(0.02, 0.62, ancha);
		float con = smoothstep(0.0, 0.34, o * 1.42 - (1.0 - pr.x));
		h = mix(smoothstep(0.22, 0.85, mix(ancha, cerca, 0.5)), max(con, smoothstep(0.72, 0.98, cerca) * 0.92), pr.y);
	}
	vec3 c = f / piel_d;
	if (mezcla) {
		vec4 r = textureLod(regiones, UV, 0.0);
		vec4 z = vec4(r.rgb, max(0.0, 1.0 - r.r - r.g - r.b));
		float wp = dot(z, zonas);
		float a = wp * dot(z, fuerza_p) * (1.0 - clamp(textureLod(datos_p, UV, 2.0).g * 1.7, 0.0, 1.0));
		float b = (1.0 - wp) * dot(z, fuerza_m) * (1.0 - clamp(textureLod(datos_m, UV, 2.0).g * 1.7, 0.0, 1.0));
		// de cada papa se toma el dibujo (cejas, arrugas, labios) y no la luz de su foto: asi no se nota
		// donde empieza una cara y termina la otra
		vec3 gb = lin(textureLod(foto, UV, 6.0).rgb, s) / piel_d;
		vec3 fp = lin(texture(foto_p, UV).rgb, s);
		vec3 fm = lin(texture(foto_m, UV).rgb, s);
		vec3 cpa = mix(fp / piel_p, fp / max(lin(textureLod(foto_p, UV, 6.0).rgb, s), vec3(0.02)) * gb, 0.72);
		vec3 cma = mix(fm / piel_m, fm / max(lin(textureLod(foto_m, UV, 6.0).rgb, s), vec3(0.02)) * gb, 0.72);
		// el bigote de un papa no se hereda
		a *= 1.0 - bigote_p * smoothstep(0.352, 0.368, UV.y) * exp(-pow(abs(UV.x - 0.5) / 0.13, 6.0));
		vec3 cm = cpa * a + cma * b + c * (1.0 - a - b);
		float suave = min(smoothstep(0.35, 1.0, textureLod(regiones, UV, 3.6).a), textureLod(regiones, UV, 1.5).a);
		c = mix(c, cm, suave * (1.0 - h));
	}
	// al oscurecer la piel, labios y sombras se comprimen un poco (la foto venia de piel mas clara)
	float cambio = clamp(dot(piel_d, vec3(0.333)) / max(dot(piel, vec3(0.333)), 0.01) - 1.0, 0.0, 3.0);
	c = pow(max(c, vec3(0.0)), vec3(1.0 - 0.08 * min(cambio, 2.0)));
	vec3 cp = c * piel;
	// la orilla del cuello se funde con la piel del cuerpo
	cp = mix(cp, mix(nuca_d, cuello_d, frente) / piel_d * piel, es_boca ? 0.0 : smoothstep(0.0, 0.20, COLOR.g));
	float pb = 0.0;
	if (!es_boca && pecas > 0.0) {
		float zona = smoothstep(0.285, 0.33, UV.y) * (1.0 - smoothstep(0.375, 0.42, UV.y)) * exp(-pow(abs(UV.x - 0.5) / 0.15, 4.0));
		vec2 g = UV * 230.0;
		vec2 i = floor(g);
		float m = 0.0;
		for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
			vec2 q = i + vec2(float(x), float(y));
			vec2 o = vec2(azar(q), azar(q + 17.3));
			float r = mix(0.16, 0.42, azar(q + 5.1)) * step(0.45, azar(q + 9.7));
			m = max(m, (1.0 - smoothstep(r * 0.5, r, length(g - q - o))) * mix(0.35, 1.0, azar(q + 3.3)));
		} }
		cp *= mix(vec3(1.0), vec3(0.62, 0.46, 0.36), m * zona * pecas);
	}
	if (!es_boca && barba > 0.0) {
		vec3 rb = lin(texture(foto_b, UV).rgb, s) / piel_b;
		float baja = smoothstep(0.372, 0.392, UV.y) * (1.0 - smoothstep(0.52, 0.60, UV.y)) * exp(-pow(abs(UV.x - 0.5) / 0.27, 6.0));
		pb = (1.0 - smoothstep(0.40, 0.82, rb.r)) * baja * barba * (1.0 - h);
		vec2 pl = pelitos(UV);
		// la orilla se deshace en pelos sueltos y adentro se ve la piel entre uno y otro
		pb = mix(pb, clamp(pb * 0.62 + smoothstep(0.12, 0.62, pb) * pl.x * 0.95, 0.0, 1.0), pl.y);
		cp = mix(cp, pelo_b * (0.55 + 1.1 * rb.g) * mix(1.0, 0.55 + 1.05 * pl.x, pl.y), clamp(pb * 1.12, 0.0, 0.95));
	}
	if (!es_boca && barba_propia > 0.0 && barba <= 0.0) {
		float baja = smoothstep(0.372, 0.392, UV.y) * (1.0 - smoothstep(0.52, 0.60, UV.y)) * exp(-pow(abs(UV.x - 0.5) / 0.27, 6.0));
		float q = (1.0 - smoothstep(0.40, 0.85, f.r / piel_d.r)) * baja * (1.0 - h);
		vec2 pl = pelitos(UV);
		cp *= mix(1.0, 0.72 + 0.75 * pl.x, q * pl.y);
		pb = q * 0.8;
	}
	if (es_boca) { cp = f * 0.9; }
	// el color del pelo se pone por brillo, no multiplicando: asi los reflejos de la foto no salen como manchas
	float hilo = suave(giro * 26.0) * 0.6 + suave(giro * 95.0) * 0.4;
	if (corte > 0.0 && vpelo > 0.55 && alto < corte + (hilo - 0.5) * 0.042) { discard; }
	float lp = dot(pelo, vec3(0.3, 0.59, 0.11));
	float rel = clamp(pow(dot(f, vec3(0.3, 0.59, 0.11)) / max(dot(pelo_d, vec3(0.3, 0.59, 0.11)), 0.0005), 0.62), 0.32, mix(1.9, 1.16, smoothstep(0.10, 0.45, lp)));
	rel = mix(rel, clamp(rel, 0.52, 1.24), tenido * 0.8);
	vec3 ch = mix(f, pelo * rel, tenido);
	float baja_p = 1.0 - smoothstep(alturas.x + 0.02, mix(alturas.x, alturas.y, 0.62), alto + (hilo - 0.5) * 0.05);
	ch = mix(ch, color_puntas * rel, clamp(baja_p * puntas, 0.0, 1.0));
	ch = mix(ch, color_puntas * rel, smoothstep(0.70, 0.86, suave(giro * 52.0)) * smoothstep(alturas.y, mix(alturas.y, alturas.x, 0.35), alto) * mechas);
	if (calva > 0.5) {
		// cuero cabelludo: la piel se asoma apenas entre raices del color del pelo
		ch = mix(cp * vec3(0.80, 0.74, 0.70), pelo * (0.35 + 0.9 * min(dot(f, vec3(0.33)), 0.125) / 0.095 * 0.35), s ? 0.97 : 0.86);   // en la web la piel de abajo se notaba de mas
	}
	float cav = mix(1.0, smoothstep(0.30, 0.52, d.b), 0.45);
	vec3 col = mix(cp * 0.88, ch * 0.85, h);
	float rug = mix(mix(0.66, 0.42, clamp(d.r * 2.2, 0.0, 1.0)) + (0.5 - d.b) * 0.30, 0.60, h);
	float esp = mix(0.30 * cav, 0.03, h);
	if (calva > 0.5) { rug = mix(rug, 0.95, h); esp = mix(esp, 0.0, h); }
	rug = mix(rug, 0.72, pb);
	esp = mix(esp, 0.12, pb);
	vec3 nm = texture(relieve, UV).rgb;
	if (gorra.a > 0.5 && !es_boca) {
		float g = smoothstep(0.35, 0.65, vpelo);
		col = mix(col, lin(gorra.rgb, s), g);
		rug = mix(rug, 0.35, g);
		esp = mix(esp, 0.4, g);
		nm = mix(nm, vec3(0.5, 0.5, 1.0), g);
	}
	reves = FRONT_FACING ? 0.0 : 1.0;
	ALBEDO = fuera(s ? col * mix(0.84, 0.64, h) : col, s);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rug;
	SPECULAR = esp;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = es_boca ? 0.0 : 0.20 * (1.0 - h);
#endif
}

#if CURRENT_RENDERER != RENDERER_FORWARD_PLUS
// En el telefono no hay dispersion bajo la piel: se imita aqui. La luz envuelve la cara, el rojo llega
// mas lejos que el azul en la orilla de la sombra, y el brillo tiene dos capas (poro y grasa).
float ggx(float nh, float a) { float a2 = a * a; float f = (nh * a2 - nh) * nh + 1.0; return a2 / (PI * f * f); }
void light() {
	// en sRGB el sol pesa el triple de lo que debe: se comprime lo que pasa de uno
	float fz = max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) * ATTENUATION / PI;
	vec3 lc = LIGHT_COLOR * (OUTPUT_IS_SRGB && fz > 1.0 ? pow(fz, -0.5455) : 1.0);
	DIFFUSE_LIGHT += reves * lc / PI * (LIGHT_IS_DIRECTIONAL ? 0.15 : ATTENUATION * 0.24);
	float nl = dot(NORMAL, LIGHT);
	vec3 envuelve = mix(vec3(0.27, 0.15, 0.10), vec3(0.10), clamp(vpelo, 0.0, 1.0));
	vec3 d = clamp((vec3(nl) + envuelve) / (vec3(1.0) + envuelve), 0.0, 1.0);
	d = d * d * (3.0 - 2.0 * d) * 0.35 + d * 0.65;
	vec3 at = pow(vec3(clamp(ATTENUATION, 0.0001, 1.0)), vec3(0.80, 0.97, 1.03)) * step(0.0005, ATTENUATION);
	at = LIGHT_IS_DIRECTIONAL ? at : vec3(ATTENUATION);
	DIFFUSE_LIGHT += (1.0 - reves) * d * at * lc / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float vh = clamp(dot(VIEW, h), 0.0, 1.0);
	float f = 0.028 + 0.972 * pow(1.0 - vh, 5.0);
	float r = ROUGHNESS;
	float lob = mix(ggx(nh, r * r), ggx(nh, r * r * 0.42), 0.22);
	float gv = 0.25 / max(0.18, mix(clamp(nl, 0.0, 1.0), 1.0, 0.3) * mix(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.0, 0.3));
	SPECULAR_LIGHT += vec3(lob * f * gv * clamp(nl, 0.0, 1.0)) * ATTENUATION * lc * SPECULAR_AMOUNT * (1.0 - reves) * mix(vec3(1.0), ALBEDO * 3.0, clamp(vpelo, 0.0, 1.0));
}
#endif
