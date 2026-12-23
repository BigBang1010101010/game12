shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
// Pelo largo: laminas con mechones de foto. El color se pone por brillo (no multiplicando) para que los reflejos de la
// foto no salgan como manchas; el corte, el volumen, las mechas y las puntas los elige cada quien en el espejo.
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 propio = vec3(0.05);        // color medio del pelo en la foto
uniform vec3 color = vec3(0.05);         // color que se quiere
uniform float tenido = 0.0;              // 0 = el de la foto
uniform vec3 color_puntas = vec3(0.05);
uniform float puntas = 0.0;              // cuanto se aclaran las puntas (degradado)
uniform float mechas = 0.0;              // rayitos regados
uniform float corte = -9.0;              // altura donde se corta (m, en reposo)
uniform float volumen = 0.0;
uniform vec2 alturas = vec2(1.30, 1.72); // de donde a donde va el pelo
uniform vec3 centro = vec3(0.0, 1.60, 0.0);
instance uniform float gorro : instance_index(1) = 0.0;
varying float alto;
varying vec2 lugar;
varying vec3 hebra;
varying float corre;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float suave(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(azar(vec2(i, 7.0)), azar(vec2(i + 1.0, 7.0)), f); }

void vertex() {
	alto = VERTEX.y;
	vec3 d = VERTEX - centro;
	lugar = vec2(atan(d.x, d.z), VERTEX.y);
	// mas o menos volumen: crece hacia afuera, nada en la raiz
	VERTEX += normalize(d * vec3(1.0, 0.45, 1.0)) * volumen * smoothstep(0.075, 0.16, length(d));
}

void fragment() {
	vec4 c = texture(foto, UV);
	float a = c.a * (gorro > 0.0 ? 0.0 : 1.0);
	// el corte no es una linea: cada mechon termina donde quiere
	float hilo = suave(lugar.x * 26.0) * 0.6 + suave(lugar.x * 95.0) * 0.4;
	float orilla = corte + (hilo - 0.5) * 0.042;
	a *= smoothstep(orilla - 0.004, orilla + 0.010, alto);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float lm = max(dot(propio, vec3(0.3, 0.59, 0.11)), 0.0005);
	float rel = mix(clamp(pow(l / lm, 0.62), 0.32, 1.9), clamp(pow(l / lm, 0.40), 0.52, 1.24), max(tenido, puntas));
	vec3 base = mix(c.rgb, color * rel, tenido);
	float t = 1.0 - smoothstep(alturas.x + 0.02, mix(alturas.x, alturas.y, 0.62), alto + (hilo - 0.5) * 0.05);
	base = mix(base, color_puntas * rel, clamp(t * puntas, 0.0, 1.0));
	float ray = smoothstep(0.70, 0.86, suave(lugar.x * 52.0 + UV.x * 14.0)) * smoothstep(alturas.y, mix(alturas.y, alturas.x, 0.35), alto);
	base = mix(base, color_puntas * rel, ray * mechas);
	// la raiz y lo de adentro quedan mas oscuros
	base *= mix(0.80, 1.06, smoothstep(alturas.y, mix(alturas.y, alturas.x, 0.5), alto));
	ALBEDO = base * 0.88;
	ALPHA = a;
	ROUGHNESS = 0.55;
	SPECULAR = 0.0;   // el reflejo del cuarto en laminas planas sale como manchas grises: el brillo lo pone light()
	// por donde corre la hebra: a lo largo de la v de la textura
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec2 dux = dFdx(UV);
	vec2 duy = dFdy(UV);
	float det = dux.x * duy.y - duy.x * dux.y;
	vec3 tv = (dpy * dux.x - dpx * duy.x) * sign(det);
	hebra = length(tv) > 1e-9 ? normalize(tv) : vec3(0.0, 1.0, 0.0);
	corre = (rel - 1.0) * 0.16 + (azar(floor(UV * vec2(420.0, 6.0))) - 0.5) * 0.10;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

// Los mechones son laminas: con luz normal cada una brilla por su lado y se ven placas grises. La luz las rodea y el
// brillo corre a lo ancho del cabello, como en el pelo de verdad: uno blanco angosto y otro mas ancho del color del pelo.
float brillo(vec3 t, vec3 h, float n) { float d = dot(t, h); return smoothstep(-1.0, 0.0, d) * pow(sqrt(max(1.0 - d * d, 0.0)), n); }
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.9) / 1.9, 0.0, 1.0);
	d = mix(0.45, d, 0.60);
	DIFFUSE_LIGHT += d * mix(ATTENUATION, sqrt(ATTENUATION), 0.25) * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	vec3 t1 = normalize(hebra + NORMAL * (corre + 0.10));
	vec3 t2 = normalize(hebra + NORMAL * (corre - 0.14));
	float mira = clamp(dot(NORMAL, LIGHT) * 0.8 + 0.4, 0.0, 1.0);
	SPECULAR_LIGHT += (vec3(0.010) * brillo(t1, h, 90.0) + ALBEDO * 0.60 * brillo(t2, h, 22.0)) * mira * ATTENUATION * LIGHT_COLOR;
	// a contraluz la orilla se enciende
	float at = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += ALBEDO * at * 0.55 * ATTENUATION * LIGHT_COLOR;
}
