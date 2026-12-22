shader_type spatial;
render_mode cull_back;
// Piezas lisas (columnas, cornisas, marcos, faroles): color de siempre con grano, relieve y suciedad de material real.
uniform sampler2D grano : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
global uniform float nieve;
uniform float metros = 1.6;
uniform float rugosidad = 0.72;
varying vec3 mundo;
varying vec3 nm;
varying vec3 col;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 c = COLOR.rgb;
	col = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}
void fragment() {
	vec3 n = normalize(nm);
	vec3 a = abs(n);
	vec3 t = a.y > 0.7 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x) + 1e-5);
	vec3 b = a.y > 0.7 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec2 u = vec2(dot(mundo, t), dot(mundo, b)) / metros;
	vec3 g = texture(grano, u).rgb;
	vec3 r = texture(nr, u).rgb;
	float man = texture(ruido, vec2(dot(mundo, t) * 0.35, mundo.y * 0.06)).r;
	ALBEDO = col * (0.72 + dot(g, vec3(0.333)) * 0.75) * (0.86 + man * 0.24);
	ALBEDO = mix(ALBEDO, vec3(0.48, 0.505, 0.545), nieve * smoothstep(0.55, 0.85, n.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + (t * (r.x - 0.5) + b * (r.y - 0.5)) * 0.9), 0.0)).xyz);
	ROUGHNESS = clamp(rugosidad * (0.7 + r.z * 0.5), 0.2, 1.0);
	SPECULAR = 0.35;
}
