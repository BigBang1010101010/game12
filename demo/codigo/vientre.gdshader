shader_type spatial;
render_mode cull_front, unshaded, fog_disabled;
// La pared del vientre vista desde dentro: carne tibia, venas que laten y la luz de afuera que se cuela
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D venas : filter_linear_mipmap, repeat_enable;
uniform float pulso = 0.0;
uniform float claro = 0.0;          // al nacer todo se vuelve luz
uniform vec3 hacia_luz = vec3(0.3, 0.8, -0.4);
varying vec3 dir;
void vertex() { dir = normalize(VERTEX); }
void fragment() {
	vec3 d = normalize(dir);
	vec2 uv = vec2(atan(d.z, d.x) / 6.28318, acos(clamp(d.y, -1.0, 1.0)) / 3.1416);
	float n = textureLod(ruido, uv * vec2(3.0, 2.0) + TIME * 0.004, 0.0).r;
	float n2 = textureLod(ruido, uv * vec2(9.0, 6.0) - TIME * 0.006, 0.0).r;
	float v = textureLod(venas, uv * vec2(2.0, 1.5), 0.0).r;
	float vena = smoothstep(0.035, 0.0, abs(v - 0.5)) * (0.6 + 0.4 * n2);
	float vena2 = smoothstep(0.02, 0.0, abs(textureLod(venas, uv * vec2(5.0, 3.5) + 0.3, 0.0).r - 0.5)) * 0.5;
	float luz = pow(max(dot(d, normalize(hacia_luz)), 0.0), 3.0);
	vec3 carne = mix(vec3(0.20, 0.025, 0.02), vec3(0.55, 0.12, 0.07), n * 0.8 + luz * 0.6);
	carne = mix(carne, vec3(0.95, 0.42, 0.18), luz * 0.75);
	carne = mix(carne, vec3(0.16, 0.01, 0.02), (vena * 0.45 + vena2 * 0.22) * (1.0 - luz * 0.5));
	carne += vec3(0.5, 0.06, 0.04) * (vena + vena2) * pulso * 0.35;
	carne *= (0.85 + 0.25 * pulso) * mix(0.34, 0.75, luz);
	ALBEDO = mix(carne, vec3(1.0, 0.97, 0.92), claro);
}
