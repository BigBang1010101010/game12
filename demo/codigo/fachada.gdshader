shader_type spatial;
render_mode cull_back, diffuse_burley;
// Fachadas: ventanas y puertas salen del atlas; el muro (ladrillo, piedra, arenisca) es material escaneado
// a tamano real, en coordenadas del mundo, con relieve propio.
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D luz : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D muro : filter_linear_mipmap, repeat_disable;
uniform sampler2D ladrillo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ladrillo_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arenisca : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arenisca_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concreto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concreto_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float noche = 0.0;
uniform sampler2D oclusion : filter_linear, repeat_disable;
uniform vec4 marco = vec4(-520.0, -560.0, 1120.0, 990.0);
varying vec3 mundo;
varying vec3 nm;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 c = texture(color, UV).rgb;
	vec3 lz = texture(luz, UV).rgb;
	float vidrio = smoothstep(0.12, 0.3, dot(lz, vec3(0.33)));
	vec3 n = normalize(nm);
	vec3 t = normalize(vec3(n.z, 0.0, -n.x) + 1e-5);
	vec2 q = vec2(dot(mundo, t), mundo.y);
	vec3 m = texture(muro, UV).rgb;
	float rug = 0.9;
	NORMAL_MAP = texture(relieve, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	if (max(m.r, max(m.g, m.b)) > 0.3) {
		vec3 w;
		vec3 r;
		float g = texture(ruido, q * 0.05).r;
		if (m.r > 0.4) {
			vec2 u = q / 1.15;
			w = texture(ladrillo, u).rgb;
			r = texture(ladrillo_nr, u).rgb;
			w *= mix(vec3(1.25, 0.92, 0.82), vec3(1.05, 0.80, 0.74), g);
		} else if (m.b > 0.4) {
			vec2 u = q / 2.6;
			w = texture(arenisca, u).rgb * vec3(1.35, 0.92, 0.66);
			r = texture(arenisca_nr, u).rgb;
		} else if (m.g > 0.75) {
			vec2 u = q / 2.4;
			w = texture(piedra, u).rgb * vec3(1.15, 1.13, 1.12);
			r = texture(piedra_nr, u).rgb;
		} else {
			// concreto colado: juntas cada 1.2 x 2.4 m
			w = texture(concreto, q / 2.8).rgb * vec3(1.28, 1.34, 1.42);
			r = texture(concreto_nr, q / 2.8).rgb;
			vec2 j = abs(fract(q / vec2(2.4, 1.2)) - 0.5) * vec2(2.4, 1.2);
			float junta = smoothstep(0.012, 0.0, min(1.2 - j.x, 0.6 - j.y));
			w *= 1.0 - junta * 0.55;
		}
		// manchas de lluvia y polvo hacia abajo
		w *= 0.80 + 0.36 * g;
		w *= mix(0.78, 1.0, smoothstep(0.0, 1.3, mundo.y + g * 0.5));
		c = w;
		rug = r.z;
		vec3 nn = normalize(n + (t * (r.x - 0.5) + vec3(0.0, 1.0, 0.0) * (r.y - 0.5)) * 2.6);
		NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	}
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = mix(rug, 0.04, vidrio);
	SPECULAR = mix(0.3, 1.0, vidrio);
	METALLIC = vidrio * 0.35;
	// entre edificios juntos y al pie del muro llega menos cielo
	float oc = texture(oclusion, (mundo.xz + n.xz * 1.6 - marco.xy) / marco.zw).r;
	AO = mix(clamp(oc / 0.62, 0.30, 1.0), 1.0, smoothstep(2.0, 16.0, mundo.y)) * mix(0.62, 1.0, smoothstep(0.0, 0.7, mundo.y)) * (vidrio > 0.5 ? 1.0 : 0.94);
	AO_LIGHT_AFFECT = 0.12;
	// COLOR.a es un numero al azar por ventana: decide si esta encendida
	float on = step(COLOR.a, 0.48) * smoothstep(0.15, 0.6, noche);
	EMISSION = lz * on * (0.55 + COLOR.a);
}
