shader_type spatial;
render_mode cull_disabled;
// Pelo de hebras reales: cada hebra es una cinta finisima que siempre mira a la camara.
// El brillo corre a lo ancho de la hebra (modelo Kajiya-Kay, dos reflejos: uno claro y otro del color del pelo).
uniform vec3 color : source_color = vec3(0.16, 0.1, 0.07);
uniform float grueso = 0.00030;
varying vec3 hebra;
varying float azar;
varying float hueco;
varying float largo;
void vertex() {
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	vec3 v = cam - VERTEX;
	float dist = length(v);
	vec3 t = normalize(TANGENT);
	vec3 lado = normalize(cross(t, v / dist));
	// nunca mas delgada que un pixel: de lejos no parpadea
	float w = max(abs(UV.x), dist * grueso) * sign(UV.x + 1e-9) * step(1e-6, abs(UV.x));
	VERTEX += lado * w;
	hebra = normalize((MODELVIEW_MATRIX * vec4(t, 0.0)).xyz);
	azar = UV2.x;
	hueco = UV2.y;
	largo = UV.y;
}
void fragment() {
	float raiz = mix(0.55, 1.0, smoothstep(0.0, 0.4, largo));
	vec3 c = color * (0.75 + 0.5 * azar) * raiz;
	c = mix(c, c * vec3(1.18, 1.0, 0.82), smoothstep(0.5, 1.0, largo) * 0.5);
	ALBEDO = c;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	AO = hueco;
	ROUGHNESS = 0.5;
	SPECULAR = 0.0;
}
void light() {
	vec3 t = normalize(hebra);
	vec3 n = normalize(NORMAL);
	float corr = (azar - 0.5) * 0.25;
	float nl = clamp((dot(n, LIGHT) + 0.3) / 1.3, 0.0, 1.0);
	float tl = dot(t, LIGHT);
	DIFFUSE_LIGHT += (nl * 0.8 + 0.2 * sqrt(max(0.0, 1.0 - tl * tl)) * nl) * hueco * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float a = dot(normalize(t + n * (0.12 + corr)), h);
	float b = dot(normalize(t - n * (0.18 - corr)), h);
	float s1 = pow(sqrt(max(0.0, 1.0 - a * a)), 140.0) * 0.010;
	float s2 = pow(sqrt(max(0.0, 1.0 - b * b)), 28.0);
	SPECULAR_LIGHT += (vec3(s1) + (color * 1.1 + 0.002) * s2 * 0.30) * nl * hueco * ATTENUATION * LIGHT_COLOR;
}
