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
	// hojarasca
	float d = texture(donde_hojas, (mundo.xz - marco.xy) / marco.zw).r * cantidad_hojas;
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
	ALBEDO = c * COLOR.rgb;
	vec3 t = abs(n.y) > 0.6 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(-n.z, 0.0, n.x) + 1e-5);
	vec3 b = abs(n.y) > 0.6 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + t * rel.x + b * rel.y), 0.0)).xyz);
	ROUGHNESS = clamp(rug, 0.3, 1.0);
	SPECULAR = 0.3;
}
