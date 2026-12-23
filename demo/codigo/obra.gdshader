shader_type spatial;
render_mode cull_back;
// Interiores: el color de cada pieza por la veta, la trama o el grano de un material escaneado.
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 media = vec3(0.5);
uniform float escala = 1.0;
uniform float fuerza = 1.0;
uniform float relieve = 1.0;
uniform float brillo = 1.0;
uniform float pelusa = 0.0;
uniform float viveza = 1.0;          // las maderas de la foto salen muy naranjas con lampara
uniform vec3 sala = vec3(0.0);       // ancho, alto y fondo del cuarto: las esquinas reciben menos luz
varying vec3 col;
varying vec3 lugar;
varying vec3 cara;
void vertex() {
	vec3 c = COLOR.rgb;
	lugar = VERTEX;
	cara = NORMAL;
	col = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}
void fragment() {
	vec2 u = UV * escala;
	vec3 f = texture(foto, u).rgb;
	vec3 r = texture(nr, u).rgb;
	vec3 al = clamp(col * mix(vec3(1.0), f / media, fuerza), 0.0, 1.0);
	ALBEDO = mix(vec3(dot(al, vec3(0.3, 0.59, 0.11))), al, viveza);
	if (sala.x > 0.0) {
		vec3 c = abs(normalize(cara));
		float ao = 1.0;
		if (c.y < 0.7) { ao *= 1.0 - 0.46 * exp(-max(lugar.y, 0.0) / 0.32); ao *= 1.0 - 0.34 * exp(-max(sala.y - lugar.y, 0.0) / 0.45); }
		if (c.x < 0.7) { ao *= 1.0 - 0.40 * exp(-max(sala.x * 0.5 - abs(lugar.x), 0.0) / 0.40); }
		if (c.z < 0.7) { ao *= 1.0 - 0.40 * exp(-max(sala.z * 0.5 - abs(lugar.z), 0.0) / 0.40); }
		AO = ao;
		AO_LIGHT_AFFECT = 0.55;
	}
	// relieve sin tangentes guardadas: se sacan de la propia pantalla
	vec3 p1 = dFdx(VERTEX);
	vec3 p2 = dFdy(VERTEX);
	vec2 u1 = dFdx(UV);
	vec2 u2 = dFdy(UV);
	vec3 n = normalize(NORMAL);
	vec3 a = cross(p2, n);
	vec3 b = cross(n, p1);
	vec3 t = a * u1.x + b * u2.x;
	vec3 v = a * u1.y + b * u2.y;
	float k = inversesqrt(max(max(dot(t, t), dot(v, v)), 1e-12));
	vec2 x = (r.xy - 0.5) * 2.0 * relieve;
	NORMAL = normalize(n + (t * x.x - v * x.y) * k * (FRONT_FACING ? 1.0 : -1.0));
	ROUGHNESS = clamp(r.z / brillo, 0.12, 1.0);
	SPECULAR = 0.42;
	RIM = pelusa;
	RIM_TINT = 0.8;
}
