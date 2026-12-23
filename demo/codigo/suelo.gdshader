shader_type spatial;
render_mode diffuse_burley;
// Suelo escaneado en coordenadas del mundo: dos escalas mezcladas para que no se note la repeticion,
// relieve y rugosidad reales, y hojarasca que se junta cerca de los arboles.
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hojas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hojas_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D donde_hojas : filter_linear, repeat_disable;
uniform sampler2D altura : filter_linear, repeat_disable;
uniform vec4 marco = vec4(-520.0, -560.0, 1120.0, 990.0);
uniform vec3 tono_a : source_color = vec3(1.0);
uniform vec3 tono_b : source_color = vec3(1.0);
uniform float metros = 2.0;
uniform float relieve = 1.0;
uniform float cantidad_hojas = 1.0;
uniform float mezcla = 0.5;
uniform bool terreno = false;
// orilla entre pasto y camino, tierra que se asoma ahi y hojas sueltas regadas
uniform sampler2D orilla : filter_linear, repeat_disable;
uniform sampler2D pasto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sueltas : source_color, filter_linear_mipmap, repeat_disable;
uniform float detalle = 0.0;
uniform vec3 pasto_a : source_color = vec3(1.0);
uniform vec3 pasto_b : source_color = vec3(1.0);
// r cielo que se alcanza a ver, g sombra de las copas, b altura del techo (tools/oclusion.py)
uniform sampler2D oclusion : filter_linear_mipmap, repeat_disable;
global uniform float nieve;
global uniform float hojarasca;
global uniform float verde;
varying vec3 mundo;
varying vec3 nor_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (terreno) {
		vec2 u = (mundo.xz - marco.xy + 0.5) / marco.zw;
		vec2 p = 1.0 / marco.zw;
		float h = textureLod(altura, u, 0.0).r;
		float hx = textureLod(altura, u + vec2(p.x, 0.0), 0.0).r - textureLod(altura, u - vec2(p.x, 0.0), 0.0).r;
		float hz = textureLod(altura, u + vec2(0.0, p.y), 0.0).r - textureLod(altura, u - vec2(0.0, p.y), 0.0).r;
		VERTEX.y += h;
		mundo.y += h;
		NORMAL = normalize(vec3(-hx * 0.5, 1.0, -hz * 0.5));
	}
	nor_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 azar(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yxz + 33.33);
	return fract((a.xxy + a.yzz) * a.zyx);
}

// una capa de hojas caidas: una por celda, con lugar, giro y color al azar
vec4 hoja_en(vec2 p, float celda, float cuantas, float semilla, vec2 dx, vec2 dy) {
	vec2 id = floor(p / celda);
	vec3 a = azar(id + semilla);
	vec3 b = azar(id * 1.7 + semilla + 41.0);
	if (a.z > cuantas) { return vec4(0.0); }
	float tam = mix(0.085, 0.135, b.x);
	vec2 l = p - (id + 0.5 + (a.xy - 0.5) * 0.55) * celda;
	float g = b.y * 6.283;
	mat2 r = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * (1.0 / tam);
	l = r * l + 0.5;
	if (l.x < 0.02 || l.x > 0.98 || l.y < 0.02 || l.y > 0.98) { return vec4(0.0); }
	float cual = floor(b.z * 3.99);
	vec4 c = textureGrad(sueltas, vec2((l.x + cual) * 0.25, l.y), r * dx * vec2(0.25, 1.0), r * dy * vec2(0.25, 1.0));
	return vec4(c.rgb * mix(0.55, 1.0, a.x), step(0.45, c.a));
}

void fragment() {
	vec3 n = normalize(nor_mundo);
	vec2 q = abs(n.y) > 0.6 ? mundo.xz : vec2(dot(mundo.xz, normalize(vec2(-n.z, n.x) + 1e-5)), mundo.y);
	vec2 u = q / metros;
	mat2 giro = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 u2 = giro * u * 0.61 + vec2(0.13, 0.71);
	float g1 = texture(ruido, q * 0.011).r;
	float g2 = texture(ruido, q * 0.047 + 0.5).r;
	float g3 = texture(ruido, q * 0.21).r;
	float k = smoothstep(0.42, 0.58, g3) * mezcla;
	vec3 c = mix(texture(color, u).rgb, texture(color, u2).rgb, k);
	vec3 r = mix(texture(nr, u).rgb, texture(nr, u2).rgb, k);
	c *= mix(tono_a, tono_b, smoothstep(0.3, 0.7, g2)) * (0.84 + 0.32 * g1);
	vec2 rel = (r.xy - 0.5) * 2.0 * relieve;
	float rug = r.z;
	float cerca = 1.0 - smoothstep(28.0, 60.0, length(VERTEX));
	float dh = texture(donde_hojas, (mundo.xz - marco.xy) / marco.zw).r * hojarasca;
	if (terreno) { c *= mix(vec3(1.0), vec3(0.72, 1.12, 0.62), verde); }
	float limpio = 0.0;   // caminos: la pala pasa y queda nieve en las orillas
	if (detalle > 0.5 && abs(n.y) > 0.6) {
		float sd = (texture(orilla, (mundo.xz - marco.xy) / marco.zw).r - 0.5) * 4.0;
		float dien = (texture(ruido, q * 0.55).r - 0.5) * 0.75 + (g3 - 0.5) * 0.5;
		vec3 pa = texture(pasto, q / 2.2).rgb;
		vec3 verdor = pa * mix(pasto_a, pasto_b, smoothstep(0.3, 0.7, g2)) * (0.84 + 0.32 * g1);
		vec3 tierra = vec3(0.115, 0.082, 0.052) * (0.55 + 3.2 * dot(pa, vec3(0.33)));
		if (terreno) {
			// el pasto ralea y deja ver tierra antes de llegar al camino
			float t = 1.0 - smoothstep(0.02, 0.42, sd + dien * 0.55);
			c = mix(c, tierra, t * 0.85);
			// zonas gastadas y mas secas
			c *= mix(vec3(1.0), vec3(1.12, 1.0, 0.80), smoothstep(0.55, 0.8, g1) * 0.5);
		} else {
			// el camino se deshace en tierra y pasto pisado
			float t = 1.0 - smoothstep(0.03, 0.22, -sd + dien * 0.55);
			float polvo = 1.0 - smoothstep(0.0, 1.1, -sd + dien);
			c = mix(c, c * vec3(0.80, 0.74, 0.64), polvo * 0.6);
			c = mix(c, mix(tierra, verdor * 0.92, step(0.62, t)), smoothstep(0.35, 0.6, t));
			rug = mix(rug, 0.95, smoothstep(0.3, 0.6, t));
			limpio = smoothstep(0.1, 0.9, -sd + dien * 0.8);
			// manchas de humedad y paso de la gente
			float h2 = smoothstep(0.58, 0.72, texture(ruido, q * 0.031 + 0.3).r);
			c *= 1.0 - 0.28 * h2;
			rug *= 1.0 - 0.30 * h2;
		}
	}
	// hojarasca
	float d = texture(donde_hojas, (mundo.xz - marco.xy) / marco.zw).r * cantidad_hojas * hojarasca;
	if (d > 0.02) {
		vec4 h = texture(hojas, q / 1.9);
		vec3 hn = texture(hojas_nr, q / 1.9).rgb;
		float grano = dot(h.rgb, vec3(0.5));
		float m = smoothstep(0.0, 0.25, d * (0.35 + 1.1 * g3) - 0.42 + (grano - 0.12) * 0.9);
		vec3 oto = mix(vec3(3.6, 1.9, 0.75), vec3(4.0, 2.7, 0.9), g2);
		c = mix(c, h.rgb * oto, m);
		rel = mix(rel, (hn.xy - 0.5) * 2.4, m);
		rug = mix(rug, 0.85, m);
	}
	if (detalle > 0.5 && cerca > 0.01 && abs(n.y) > 0.6) {
		vec2 dx = dFdx(q), dy = dFdy(q);
		float cu = clamp(0.05 * hojarasca + dh * 0.85, 0.0, 0.9) * cerca;
		for (int i = 0; i < 2; i++) {
			float ce = i == 0 ? 0.31 : 0.23;
			vec4 so = hoja_en(q + vec2(0.012, 0.016) + float(i) * 7.3, ce, cu, float(i) * 17.0, dx, dy);
			c *= 1.0 - 0.45 * so.a;
			vec4 ho = hoja_en(q + float(i) * 7.3, ce, cu, float(i) * 17.0, dx, dy);
			c = mix(c, ho.rgb * 0.95, ho.a);
			rel = mix(rel, vec2(0.0), ho.a * 0.7);
			rug = mix(rug, 0.6, ho.a);
		}
	}
	vec3 tinte = COLOR.rgb;
	if (nieve > 0.01) {
		float grueso = nieve * (1.0 - 0.93 * limpio) - (1.0 - g3) * 0.35 * (1.0 - nieve);
		float ms = smoothstep(0.38, 0.62, grueso + (g2 - 0.5) * 0.35) * smoothstep(0.35, 0.65, n.y);
		// azulada en las hondonadas, limpia arriba; lomitas del viento y pisadas
		float lom = texture(ruido, q * vec2(0.09, 0.16) + 0.2).r;
		vec3 nv = mix(vec3(0.30, 0.355, 0.45), vec3(0.50, 0.52, 0.55), smoothstep(0.3, 0.65, lom * 0.6 + g3 * 0.4));
		c = mix(c * (1.0 - 0.35 * nieve * limpio), nv, ms);
		tinte = mix(tinte, vec3(1.0), ms);
		float e2 = 0.05;
		vec2 gr = vec2(texture(ruido, q * 0.21 + vec2(e2, 0.0)).r - g3, texture(ruido, q * 0.21 + vec2(0.0, e2)).r - g3);
		rel = mix(rel, -gr * 2.2, ms);
		rug = mix(mix(rug, 0.45, nieve * limpio), 0.82, ms);
	}
	ALBEDO = c * tinte;
	vec3 t = abs(n.y) > 0.6 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(-n.z, 0.0, n.x) + 1e-5);
	vec3 b = abs(n.y) > 0.6 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + t * rel.x + b * rel.y), 0.0)).xyz);
	ROUGHNESS = clamp(rug, 0.3, 1.0);
	SPECULAR = 0.3;
	vec4 oc = texture(oclusion, (mundo.xz - marco.xy) / marco.zw);
	// al pie de los muros y bajo las copas llega menos cielo; el sol directo casi no lo nota
	float ao = mix(1.0, oc.r, step(abs(mundo.y), 3.0) * step(0.6, n.y)) * (1.0 - 0.42 * oc.g * step(0.6, n.y));
	AO = clamp(ao * 1.08, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.18;
}
