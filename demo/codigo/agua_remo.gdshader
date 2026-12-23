shader_type canvas_item;
// El rio del juego de remo: olas que se achican hacia el horizonte, sol en el agua y la estela de la pala
uniform float t = 0.0;
uniform vec2 pala = vec2(0.6, 0.0);
uniform float estela = 0.0;
float az(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(az(i), az(i + vec2(1, 0)), f.x), mix(az(i + vec2(0, 1)), az(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float z = UV.y;
	float lejos = 1.0 / (z + 0.07);
	vec2 p = vec2((UV.x - 0.5) * 5.5 * lejos * 0.55 + t * 1.6, lejos * 2.6);
	float o = n(p * vec2(1.0, 2.2) + vec2(0.0, t * 0.6)) * 0.55 + n(p * vec2(2.3, 4.6) - vec2(t * 0.9, 0.0)) * 0.30 + n(p * vec2(6.0, 9.0) + t) * 0.15;
	vec3 c = mix(vec3(0.42, 0.50, 0.50), vec3(0.045, 0.115, 0.135), smoothstep(0.0, 0.62, z));
	c += (o - 0.5) * mix(vec3(0.16, 0.15, 0.12), vec3(0.13, 0.17, 0.17), z);
	float sol = smoothstep(0.60, 0.82, o) * exp(-pow((UV.x - 0.72) * 2.6, 2.0)) * (1.0 - 0.55 * z);
	c += vec3(1.0, 0.74, 0.42) * sol * 0.75;
	// anillos donde entra la pala
	float d = length((UV - pala) * vec2(2.4, 1.0));
	float an = sin(d * 70.0 - t * 14.0) * exp(-d * 9.0) * estela;
	c += an * 0.22;
	c += vec3(0.85, 0.90, 0.88) * smoothstep(0.62, 0.80, n(p * 7.0 + t * 3.0)) * exp(-d * 13.0) * estela;
	COLOR = vec4(c, smoothstep(0.0, 0.035, z) * 0.94);
}
