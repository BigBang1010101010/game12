shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Agua para la alberca y el río: olas con ruido, reflejo según el ángulo y color de fondo.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 hondo : source_color = vec3(0.02, 0.18, 0.28);
uniform vec3 claro : source_color = vec3(0.18, 0.55, 0.62);
uniform vec3 cielo : source_color = vec3(0.75, 0.82, 0.86);
uniform float escala = 0.08;
uniform float velocidad = 0.04;
uniform float olas = 0.6;
uniform float alfa = 0.88;
uniform float lineas = 0.0;
uniform float causticas = 0.35;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz * escala;
	float a = texture(ruido, p + vec2(TIME * velocidad, TIME * velocidad * 0.6)).r;
	float b = texture(ruido, p * 1.7 - vec2(TIME * velocidad * 0.8, -TIME * velocidad)).r;
	vec3 n = normalize(vec3((a - 0.5) * olas, 1.0, (b - 0.5) * olas));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(hondo, claro, a * b * 1.6);
	// brillos de cáusticas en la alberca
	float caus = pow(texture(ruido, p * 3.1 + vec2(TIME * 0.05)).r * texture(ruido, p * 2.3 - vec2(TIME * 0.04)).r * 2.2, 4.0);
	c += vec3(caus) * causticas;
	// lineas del fondo de la alberca vistas a traves del agua
	if (lineas > 0.0) {
		float x = abs(fract(mundo.z / 2.5 + 0.5) - 0.5);
		c = mix(c, hondo * 0.6, smoothstep(0.03, 0.0, x) * lineas);
	}
	ALBEDO = mix(c, cielo, fres * 0.7);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	ALPHA = mix(alfa, 1.0, fres);
}
