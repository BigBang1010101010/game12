shader_type canvas_item;
// El rio del juego de remo, a pantalla completa: cielo de la manana, la otra orilla en otono y su reflejo roto por las olas
uniform float t = 0.0;
uniform vec2 pala = vec2(0.6, 0.7);
uniform float estela = 0.0;
uniform float aspecto = 2.13;
const float H = 0.43;
float az(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(az(i), az(i + vec2(1, 0)), f.x), mix(az(i + vec2(0, 1)), az(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return n(p) * 0.52 + n(p * 2.1 + 7.3) * 0.28 + n(p * 4.3 + 3.1) * 0.14 + n(p * 8.9 + 1.7) * 0.06; }
float caja(vec2 p, vec2 a, vec2 b, float s) { return smoothstep(a.x - s, a.x + s, p.x) * (1.0 - smoothstep(b.x - s, b.x + s, p.x)) * smoothstep(a.y - s, a.y + s, p.y) * (1.0 - smoothstep(b.y - s, b.y + s, p.y)); }
// copa de arboles: altura en pantalla y color
vec3 arboles(vec2 p, float base, float alto, float esc, float semilla, vec3 fondo, float bruma) {
	float c = 0.0;
	float x = p.x * esc + semilla;
	float cel = floor(x);
	vec3 col = fondo;
	float a = 0.0;
	for (int k = -1; k <= 1; k++) {
		float q = cel + float(k);
		float r = az(vec2(q, semilla));
		float cx = q + 0.5 + (r - 0.5) * 0.7;
		float al = alto * (0.62 + 0.55 * az(vec2(q, semilla + 2.0)));
		vec2 d = vec2((x - cx) / (0.72 + 0.25 * r), (base - al * 0.52 - p.y) / (al * 0.56));
		float bor = 1.0 - length(d) + (n(p * esc * 9.0 + q) - 0.5) * 0.42;
		float m = smoothstep(0.0, 0.10, bor);
		float hu = az(vec2(q, semilla + 5.0));
		vec3 t1 = hu < 0.30 ? vec3(0.78, 0.46, 0.10) : (hu < 0.55 ? vec3(0.70, 0.22, 0.09) : (hu < 0.8 ? vec3(0.80, 0.60, 0.17) : vec3(0.30, 0.34, 0.12)));
		float luz = 0.45 + 0.75 * n(p * esc * 14.0 + 3.0) + d.y * 0.38 + d.x * 0.18;
		col = mix(col, t1 * luz, m);
		a = max(a, m);
	}
	return mix(col, vec3(0.86, 0.80, 0.74), bruma * a);
}
vec3 orilla(vec2 uv) {
	vec2 p = vec2(uv.x * aspecto + t * 0.012, uv.y);
	float y = uv.y / H;
	vec3 c = mix(vec3(0.27, 0.47, 0.74), vec3(0.98, 0.85, 0.68), smoothstep(0.05, 1.0, y));
	float nb = fb(vec2(p.x * 1.6 + t * 0.01, uv.y * 7.5));
	c = mix(c, vec3(1.0, 0.94, 0.88), smoothstep(0.50, 0.78, nb) * 0.75 * smoothstep(0.0, 0.4, y));
	float sol = length((uv - vec2(0.72, H * 0.60)) * vec2(aspecto, 1.0));
	c += vec3(1.0, 0.72, 0.40) * exp(-sol * 5.5) * 0.55;
	// casas de ladrillo con su torre blanca
	vec2 b = vec2(mod(p.x + 0.35, 1.55), uv.y);
	float muro = caja(b, vec2(0.18, H - 0.105), vec2(0.86, H), 0.0018);
	vec2 v = fract(vec2(b.x * 34.0, (H - b.y) * 40.0));
	float ven = step(0.26, v.x) * step(v.x, 0.70) * step(0.25, v.y) * step(v.y, 0.78);
	vec3 ladr = mix(vec3(0.50, 0.21, 0.15), vec3(0.92, 0.80, 0.62), ven * 0.75) * (0.86 + 0.25 * n(p * 160.0));
	c = mix(c, ladr, muro);
	float techo = caja(b, vec2(0.165, H - 0.128), vec2(0.875, H - 0.104), 0.0018);
	c = mix(c, vec3(0.30, 0.32, 0.36), techo);
	float torre = caja(b, vec2(0.488, H - 0.205), vec2(0.552, H - 0.125), 0.0015);
	c = mix(c, vec3(0.93, 0.90, 0.84) * (0.85 + 0.2 * step(0.52, b.x)), torre);
	c = mix(c, vec3(0.32, 0.36, 0.42), torre * caja(b, vec2(0.508, H - 0.185), vec2(0.532, H - 0.150), 0.001));
	float cup = 1.0 - smoothstep(0.034, 0.037, length((b - vec2(0.52, H - 0.205)) * vec2(1.0, 0.92)));
	c = mix(c, vec3(0.16, 0.36, 0.44) + 0.10 * step(0.52, b.x), cup * step(b.y, H - 0.204));
	c = mix(c, vec3(0.90, 0.80, 0.55), caja(b, vec2(0.518, H - 0.285), vec2(0.522, H - 0.235), 0.0008));
	c = arboles(p, H + 0.004, 0.105, 9.0, 3.0, c, 0.42);
	c = arboles(p * vec2(1.02, 1.0), H + 0.006, 0.070, 15.0, 11.0, c, 0.16);
	// pasto de la orilla y el murito
	c = mix(c, vec3(0.33, 0.38, 0.14) * (0.7 + 0.6 * n(p * 90.0)), smoothstep(H - 0.014, H - 0.010, uv.y));
	c = mix(c, vec3(0.42, 0.38, 0.33) * (0.7 + 0.5 * n(p * vec2(70.0, 200.0))), smoothstep(H - 0.005, H - 0.003, uv.y));
	return c;
}
void fragment() {
	vec2 uv = UV;
	vec3 c;
	if (uv.y < H) {
		c = orilla(uv);
	} else {
		float z = (uv.y - H) / (1.0 - H);
		float lejos = 1.0 / (z + 0.055);
		vec2 p = vec2((uv.x - 0.5) * aspecto * 1.35 * lejos * 0.55 + t * 1.15, lejos * 2.6);
		float o = n(p * vec2(1.0, 2.2) + vec2(0.0, t * 0.6)) * 0.55 + n(p * vec2(2.3, 4.6) - vec2(t * 0.9, 0.0)) * 0.30 + n(p * vec2(6.0, 9.0) + t) * 0.15;
		// el reflejo de la orilla se estira y se rompe con cada ola
		vec2 q = vec2(uv.x + (o - 0.5) * (0.012 + 0.05 * z), H - (uv.y - H) * 0.62 - (o - 0.5) * (0.020 + 0.13 * z));
		vec3 re = orilla(vec2(q.x, clamp(q.y, 0.0, H - 0.001)));
		float fr = mix(0.80, 0.20, smoothstep(0.0, 0.85, z)) * (0.72 + 0.55 * o);
		vec3 hondo = mix(vec3(0.16, 0.25, 0.25), vec3(0.030, 0.090, 0.105), smoothstep(0.0, 0.7, z));
		c = mix(hondo + (o - 0.5) * vec3(0.10, 0.13, 0.13), re, clamp(fr, 0.0, 1.0));
		float sol = smoothstep(0.62, 0.80, o) * exp(-pow((uv.x - 0.72) * 3.4, 2.0)) * (1.0 - 0.45 * z);
		c += vec3(1.0, 0.76, 0.46) * sol * 0.85;
		// anillos donde entra la pala
		float d = length((uv - pala) * vec2(aspecto, 2.6));
		float an = sin(d * 62.0 - t * 14.0) * exp(-d * 6.5) * estela;
		c += an * 0.20;
		c += vec3(0.86, 0.91, 0.90) * smoothstep(0.60, 0.80, n(p * 7.0 + t * 3.0)) * exp(-d * 9.0) * estela;
	}
	c = mix(c, c * vec3(0.72, 0.70, 0.72), smoothstep(0.55, 0.95, length((uv - 0.5) * vec2(1.0, 0.9)) * 1.25));
	COLOR = vec4(c, 1.0);
}
