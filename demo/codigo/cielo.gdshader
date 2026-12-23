shader_type sky;
// Cielos de verdad: fotos HDRI (Poly Haven, CC0) que se cruzan segun la hora. Cada foto viene dividida entre su
// brillo medio y comprimida con x/(1+x). El sol, la luna y las estrellas se dibujan encima.
uniform sampler2D foto_a : source_color, filter_linear, repeat_enable;
uniform sampler2D foto_b : source_color, filter_linear, repeat_enable;
uniform float cruce = 0.0;
uniform float giro_a = 0.0;
uniform float giro_b = 0.0;
uniform vec3 nivel_a = vec3(0.4);
uniform vec3 nivel_b = vec3(0.4);
uniform vec3 suelo = vec3(0.15);
uniform vec3 color_sol = vec3(0.0);
uniform vec3 luna = vec3(0.0, -1.0, 0.0);
uniform float noche = 0.0;

float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

vec3 foto(sampler2D t, vec3 d, float giro) {
	float v = acos(clamp(d.y, 0.0, 1.0)) / (PI * 0.5);
	vec3 e = textureLod(t, vec2(atan(d.x, -d.z) / TAU + 0.5 + giro, v * 0.996), 0.0).rgb;
	return e / max(vec3(1.0) - e, vec3(0.05));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(foto(foto_a, d, giro_a) * nivel_a, foto(foto_b, d, giro_b) * nivel_b, cruce);
	if (!AT_CUBEMAP_PASS) {
		if (LIGHT0_ENABLED) {
			float s = dot(d, LIGHT0_DIRECTION);
			c += color_sol * (smoothstep(0.99994, 0.99998, s) * 34.0 + pow(max(s, 0.0), 700.0) * 1.3 + pow(max(s, 0.0), 60.0) * 0.16);
		}
		if (noche > 0.01) {
			vec2 q = vec2(atan(d.x, -d.z) * 210.0 * sqrt(max(1.0 - d.y * d.y, 0.0)), d.y * 210.0);
			vec2 i = floor(q);
			float r = azar(i);
			float br = smoothstep(0.985, 1.0, r) * (1.0 - smoothstep(0.10, 0.42, length(fract(q) - 0.5)));
			c += vec3(0.75, 0.85, 1.0) * br * noche * smoothstep(0.03, 0.3, d.y) * 0.9;
			float l = dot(d, luna);
			float disco = smoothstep(0.99985, 0.99989, l);
			vec3 tx = normalize(cross(luna, vec3(0.0, 1.0, 0.0)));
			vec2 m = vec2(dot(d, tx), dot(d, cross(tx, luna))) * 62.0;
			float mar = azar(floor(m * 5.0)) * 0.16 + smoothstep(0.2, 0.8, sin(m.x * 3.1 + 1.0) * cos(m.y * 2.7)) * 0.25;
			c = mix(c, vec3(1.9, 1.85, 1.7) * (1.0 - mar), disco * noche);
			c += vec3(0.35, 0.45, 0.65) * pow(max(l, 0.0), 260.0) * 0.35 * noche;
		}
	}
	// abajo del horizonte esta el suelo: de ahi sale la luz que rebota hacia arriba
	COLOR = mix(c, suelo, smoothstep(0.0, -0.05, d.y));
}
