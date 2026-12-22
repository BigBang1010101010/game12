shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Rostro de fotografia. Con "mezcla" toma cada zona de la cara del padre o de la madre sobre el peinado elegido.
// Colores en lineal: cada foto se divide entre su propia piel y se multiplica por la piel de esta persona.
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D datos : filter_linear_mipmap_anisotropic; // r brillo, g pelo, b poros
uniform vec3 piel_d = vec3(0.6, 0.33, 0.22);
uniform vec3 cuello_d = vec3(0.5, 0.28, 0.18);
uniform vec3 piel = vec3(0.6, 0.33, 0.22);
uniform vec3 pelo_d = vec3(0.02);
uniform vec3 pelo = vec3(0.02);
uniform bool es_boca = false;
uniform bool mezcla = false;
uniform sampler2D regiones : filter_linear;
uniform sampler2D foto_p : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D foto_m : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D datos_p : filter_linear_mipmap;
uniform sampler2D datos_m : filter_linear_mipmap;
uniform vec3 piel_p = vec3(0.5);
uniform vec3 piel_m = vec3(0.5);
uniform vec4 zonas = vec4(0.5);
uniform vec4 fuerza_p = vec4(1.0);
uniform vec4 fuerza_m = vec4(1.0);
// barba tomada de otra foto (misma textura base) y pecas
uniform sampler2D foto_b : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 piel_b = vec3(0.4);
uniform float barba = 0.0;
uniform vec3 pelo_b = vec3(0.02);
uniform float pecas = 0.0;
instance uniform vec4 gorra : source_color, instance_index(0) = vec4(0.0);
instance uniform float gorro : instance_index(1) = 0.0;
varying float vpelo;
varying float alto;

void vertex() {
	vpelo = COLOR.b;
	alto = VERTEX.y;
	// bajo una gorra el pelo se aplasta
	if (gorro > 0.0) {
		VERTEX -= NORMAL * gorro * COLOR.b;
	}
}

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec3 f = texture(foto, UV).rgb;
	vec4 d = texture(datos, UV);
	float h = es_boca ? 0.0 : d.g;
	vec3 c = f / piel_d;
	if (mezcla) {
		vec4 r = texture(regiones, UV);
		vec4 z = vec4(r.rgb, max(0.0, 1.0 - r.r - r.g - r.b));
		float wp = dot(z, zonas);
		float a = wp * dot(z, fuerza_p) * (1.0 - clamp(textureLod(datos_p, UV, 2.0).g * 1.7, 0.0, 1.0));
		float b = (1.0 - wp) * dot(z, fuerza_m) * (1.0 - clamp(textureLod(datos_m, UV, 2.0).g * 1.7, 0.0, 1.0));
		vec3 cm = texture(foto_p, UV).rgb / piel_p * a + texture(foto_m, UV).rgb / piel_m * b + c * (1.0 - a - b);
		c = mix(c, cm, r.a * (1.0 - h));
	}
	// al oscurecer la piel, labios y sombras se comprimen un poco (la foto venia de piel mas clara)
	float cambio = clamp(dot(piel_d, vec3(0.333)) / max(dot(piel, vec3(0.333)), 0.01) - 1.0, 0.0, 3.0);
	c = pow(max(c, vec3(0.0)), vec3(1.0 - 0.08 * min(cambio, 2.0)));
	vec3 cp = c * piel;
	// la orilla del cuello se funde con la piel del cuerpo
	cp = mix(cp, cuello_d / piel_d * piel, es_boca ? 0.0 : clamp(COLOR.g, 0.0, 1.0));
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
		vec3 rb = texture(foto_b, UV).rgb / piel_b;
		float baja = smoothstep(0.372, 0.392, UV.y) * (1.0 - smoothstep(0.52, 0.60, UV.y)) * exp(-pow(abs(UV.x - 0.5) / 0.27, 6.0));
		pb = (1.0 - smoothstep(0.40, 0.82, rb.r)) * baja * barba * (1.0 - h);
		cp = mix(cp, pelo_b * (0.55 + 1.1 * rb.g), clamp(pb * 1.15, 0.0, 0.96));
	}
	if (es_boca) { cp = f * 0.9; }
	vec3 ch = f * (pelo / pelo_d);
	ch = mix(ch, vec3(dot(ch, vec3(0.3, 0.59, 0.11))) * pelo / max(dot(pelo, vec3(0.3, 0.59, 0.11)), 0.001), 0.6);
	float cav = mix(1.0, smoothstep(0.30, 0.52, d.b), 0.45);
	vec3 col = mix(cp * 0.88, ch * 0.85, h);
	float rug = mix(mix(0.66, 0.42, clamp(d.r * 2.2, 0.0, 1.0)) + (0.5 - d.b) * 0.30, 0.60, h);
	float esp = mix(0.30 * cav, 0.14, h);
	rug = mix(rug, 0.72, pb);
	esp = mix(esp, 0.12, pb);
	vec3 nm = texture(relieve, UV).rgb;
	if (gorra.a > 0.5 && !es_boca) {
		float g = smoothstep(0.35, 0.65, vpelo);
		col = mix(col, gorra.rgb, g);
		rug = mix(rug, 0.35, g);
		esp = mix(esp, 0.4, g);
		nm = mix(nm, vec3(0.5, 0.5, 1.0), g);
	}
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rug;
	SPECULAR = esp;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = es_boca ? 0.0 : 0.20 * (1.0 - h);
#endif
}
