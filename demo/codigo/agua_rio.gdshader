shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back, ambient_light_disabled;
// Río: olas en tres tamaños, reflejo verdadero de la orilla y del bote (otra cámara que mira desde
// abajo del agua), estela del casco y las huellas redondas que deja cada pala.
uniform sampler2D olas : filter_linear_mipmap, repeat_enable;
uniform sampler2D espejo : filter_linear, repeat_disable;
uniform float con_espejo = 1.0;
uniform vec3 hondo : source_color = vec3(0.045, 0.085, 0.085);
uniform vec3 verdoso : source_color = vec3(0.14, 0.24, 0.21);
uniform vec3 cielo_alto : source_color = vec3(0.42, 0.56, 0.72);
uniform vec3 cielo_bajo : source_color = vec3(0.86, 0.80, 0.74);
uniform float luz = 1.0;
uniform float t = 0.0;
uniform float viento = 1.0;
// el bote: z de la proa, z de la popa, velocidad (0 a 1) y x del centro
uniform vec4 bote = vec4(-8.8, 8.8, 1.0, 0.0);
// ultimas cuatro paladas: z del bote cuando salieron las palas, segundo, fuerza y sin usar
uniform vec4 paladas[4];
// el salpicon de una palada mala: x, z, segundo, fuerza
uniform vec4 golpe = vec4(0.0, 0.0, -99.0, 0.0);
uniform float primera = -5.28;       // z de la primera pala y separacion entre palas del mismo lado
uniform float paso = 2.9;
uniform float ancho_pala = 3.42;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// anillo que crece y se apaga: xy = pendiente, z = espuma
vec3 anillo(vec2 d, float edad, float fuerza, float grano) {
	if (edad < 0.0 || edad > 6.0) { return vec3(0.0); }
	float r = length(d) + 1e-4;
	float R = 0.20 + 0.26 * sqrt(edad) + edad * 0.06;
	float x = (r - R) / 0.13;
	float vive = exp(-edad * 0.62) * fuerza;
	float onda = sin(x * 2.6) * exp(-x * x * 0.55);
	float adentro = smoothstep(R, R * 0.30, r);
	vec2 giro = vec2(-d.y, d.x) / r;
	// burbujas: muchas al salir la pala, casi nada un segundo despues
	float esp = adentro * smoothstep(0.52 + edad * 0.30, 0.72 + edad * 0.30, grano) + exp(-x * x * 3.0) * smoothstep(0.50, 0.85, grano) * 0.35;
	return vec3((d / r * onda * 0.26 + giro * adentro * 0.16) * vive, esp * exp(-edad * 1.7) * fuerza * 0.8);
}

void fragment() {
	vec2 p = mundo.xz;
	float lejos = length(VERTEX);
	vec3 a = texture(olas, p / 9.5 + t * vec2(0.012, 0.021)).rgb - 0.5;
	vec3 b = texture(olas, p.yx / 3.7 + t * vec2(-0.034, 0.026)).rgb - 0.5;
	vec3 c = texture(olas, p / 1.45 + t * vec2(0.061, -0.047)).rgb - 0.5;
	vec3 g = texture(olas, p / 31.0 - t * vec2(0.004, 0.006)).rgb - 0.5;
	// rachas: hay tramos lisos y tramos rizados
	float racha = smoothstep(-0.18, 0.22, g.z);
	vec2 s = (a.xy * 0.17 + b.yx * 0.12 * (0.45 + 0.55 * racha) + c.xy * 0.085 * racha) * viento;
	s /= 1.0 + lejos * 0.010;
	float grano = texture(olas, p / 0.9).b * 0.6 + texture(olas, p.yx / 0.37 + 0.3).b * 0.4;
	float espuma = 0.0;

	// ---- huellas de las palas
	float lx = abs(p.x - bote.w);
	if (lx > 1.6 && lx < 6.4) {
		float lado = p.x > bote.w ? 0.0 : 1.0;
		for (int i = 0; i < 4; i++) {
			float edad = t - paladas[i].y;
			if (edad < 0.0 || edad > 7.0) { continue; }
			float z0 = paladas[i].x + primera + lado * paso * 0.5;
			float k = clamp(round((p.y - z0) / paso), 0.0, 3.0);
			vec3 q = anillo(vec2(lx - ancho_pala, p.y - z0 - k * paso), edad, paladas[i].z, grano);
			s += vec2(p.x > bote.w ? q.x : -q.x, q.y);
			espuma += q.z;
		}
	}
	vec3 gq = anillo((p - golpe.xy) / 1.5, (t - golpe.z) * 0.8, golpe.w, grano);
	s += gq.xy * 1.4;
	espuma += gq.z * 1.3;

	// ---- estela: dos olas en V desde la proa, el borde del casco y el hervor de la popa
	float u = p.y - bote.x;
	if (u > -0.6 && lx < 14.0) {
		float v = (lx - 0.10 - max(u, 0.0) * 0.165) / (0.16 + max(u, 0.0) * 0.006);
		float cresta = exp(-v * v) * exp(-max(u, 0.0) * 0.05) * smoothstep(-0.6, 0.4, u) * bote.z;
		s += vec2(p.x > bote.w ? 1.0 : -1.0, -0.25) * (-2.0 * v) * cresta * 0.10;
		espuma += cresta * smoothstep(0.52, 0.85, grano) * exp(-max(u, 0.0) * 0.35) * 0.8;
		float w = p.y - bote.y;
		if (w > -0.6) {
			float cola = exp(-pow(lx / (0.22 + w * 0.035), 2.0)) * exp(-max(w, 0.0) * 0.13) * smoothstep(-0.6, 0.3, w) * bote.z;
			s += (c.yx * 0.9 + b.xy * 0.5) * cola * 0.55;
			espuma += cola * smoothstep(0.50, 0.80, grano) * exp(-max(w, 0.0) * 0.30) * 0.9;
		}
	}

	vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
	vec3 nv = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	NORMAL = nv;
	float de_frente = clamp(dot(nv, VIEW), 0.0, 1.0);
	float fres = 0.025 + 0.975 * pow(1.0 - de_frente, 4.6);

	// ---- lo que se refleja
	vec3 vm = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-vm, n);
	vec3 ref = mix(cielo_bajo, cielo_alto, smoothstep(0.02, 0.55, r.y));
	if (con_espejo > 0.5) {
		vec3 der = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
		vec3 fre = normalize(vec3(der.z, 0.0, -der.x));
		vec2 mueve = vec2(dot(s, der.xz) * 0.16, dot(s, fre.xz) * 0.52) / (1.0 + lejos * 0.020);
		vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + mueve;
		uv = clamp(uv, vec2(0.003), vec2(0.997));
		// tres muestras a lo alto: en agua movida el reflejo se estira hacia quien mira
		float e = (0.004 + 0.018 * racha) / (1.0 + lejos * 0.03);
		ref = texture(espejo, uv).rgb * 0.5 + texture(espejo, clamp(uv + vec2(0.0, e), 0.003, 0.997)).rgb * 0.25 + texture(espejo, clamp(uv - vec2(0.0, e), 0.003, 0.997)).rgb * 0.25;
	}
	vec3 agua = mix(hondo, verdoso, clamp(0.35 + a.z * 1.2 + b.z * 0.5, 0.0, 1.0)) * luz;
	espuma = clamp(espuma, 0.0, 1.0);
	ALBEDO = vec3(0.86, 0.90, 0.90) * espuma;
	EMISSION = mix(agua, ref, fres) * (1.0 - espuma * 0.8) + vec3(0.80, 0.86, 0.90) * espuma * 0.22 * luz;
	ROUGHNESS = mix(0.10, 0.30, clamp(lejos / 90.0, 0.0, 1.0)) + espuma * 0.5;
	SPECULAR = 0.5 * (1.0 - espuma);
}
