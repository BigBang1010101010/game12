shader_type sky;
// Cielo con nubes reales (foto HDRI de Poly Haven) que se tiñe con la hora del día.
uniform sampler2D nubes : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 alto : source_color = vec3(0.3, 0.5, 0.8);
uniform vec3 horizonte : source_color = vec3(0.85, 0.85, 0.8);
uniform vec3 suelo : source_color = vec3(0.6, 0.6, 0.6);
uniform float dia = 1.0;
uniform float giro = 0.0;
uniform float brillo = 1.0;

float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 grad = mix(horizonte, alto, pow(y, 0.55));
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.5 + giro, acos(clamp(y, 0.0, 1.0)) / (PI * 0.5));
	vec3 foto = texture(nubes, uv).rgb;
	// nubes = lo que es mas blanco que el azul de fondo
	float nube = smoothstep(0.05, 0.4, dot(foto, vec3(0.33)) - foto.b * 0.62 + 0.18);
	float lum = dot(foto, vec3(0.3, 0.59, 0.11));
	vec3 tinte_nube = mix(horizonte * 1.05, vec3(1.0), 0.45) * (0.55 + lum * 0.7);
	vec3 c = mix(grad, foto * mix(horizonte, alto, 0.35) * 2.1, 0.55 * dia);
	c = mix(c, tinte_nube, nube * (0.35 + 0.6 * dia));
	// sol
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * (pow(s, 900.0) * 6.0 + pow(s, 30.0) * 0.18) * min(LIGHT0_ENERGY, 1.5);
	}
	// estrellas de noche
	float n = 1.0 - smoothstep(0.0, 0.25, dia);
	vec2 q = floor(uv * vec2(900.0, 260.0));
	c += vec3(step(0.9975, azar(q)) * n * smoothstep(0.02, 0.2, y) * (1.0 - nube));
	// abajo del horizonte
	c = mix(c, suelo, smoothstep(0.0, -0.08, d.y));
	COLOR = c * brillo;
}
