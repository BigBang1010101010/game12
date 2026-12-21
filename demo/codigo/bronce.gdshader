shader_type spatial;
// Bronce viejo: oscuro, con verdín donde no llega la mano y la punta del zapato izquierdo
// brillante de tanto que la frotan los visitantes.
uniform vec3 punta = vec3(0.2, 0.08, -0.8);
varying vec3 lp;
varying vec3 ln;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float ruido(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
	           mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float n = ruido(lp * 14.0) * 0.6 + ruido(lp * 40.0) * 0.4;
	vec3 bronce = mix(vec3(0.20, 0.13, 0.07), vec3(0.34, 0.23, 0.12), n);
	// verdín en lo que mira hacia arriba y en los huecos
	float verde = smoothstep(0.35, 0.9, ln.y) * smoothstep(0.45, 0.8, n) * 0.55;
	vec3 c = mix(bronce, vec3(0.22, 0.34, 0.27), verde);
	float brillo = 1.0 - smoothstep(0.04, 0.11, distance(lp, punta));
	ALBEDO = mix(c, vec3(0.86, 0.66, 0.34), brillo);
	METALLIC = mix(0.75, 1.0, brillo) * (1.0 - verde);
	ROUGHNESS = mix(0.48, 0.18, brillo) + verde * 0.35;
}
