shader_type spatial;
render_mode diffuse_lambert_wrap;
// Nieve apilada a mano: bola deformada con ruido, granos y sombra azul
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 w;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float h = textureLod(ruido, c.xz * 0.35 + c.y * 0.21, 0.0).r - 0.5;
	float h2 = textureLod(ruido, c.xz * 1.1 + c.y * 0.7, 0.0).r - 0.5;
	VERTEX += NORMAL * (h * 0.34 + h2 * 0.12);
	w = c;
}
void fragment() {
	float g = texture(ruido, w.xz * 0.9 + w.y * 0.8).r;
	float f = texture(ruido, w.zx * 4.0 + w.y * 3.1).r;
	vec3 arriba = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(NORMAL + arriba * 0.55 + vec3(g - 0.5, f - 0.5, 0.0) * 0.9);
	ALBEDO = mix(vec3(0.56, 0.60, 0.66), vec3(0.84, 0.84, 0.84), smoothstep(0.3, 0.7, g * 0.6 + f * 0.4));
	EMISSION = ALBEDO * vec3(0.10, 0.11, 0.12);   // la luz se mete en la nieve
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
