shader_type spatial;
render_mode diffuse_burley;
// Suelo sin repeticion visible: mezcla dos escalas de la textura y la mancha
// con ruido en coordenadas del mundo (parches secos, hojas caidas, humedad).
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tono_a : source_color = vec3(1.0);
uniform vec3 tono_b : source_color = vec3(1.0);
uniform vec3 manchas : source_color = vec3(1.0);
uniform float cantidad_manchas = 0.0;
uniform float variacion = 0.3;
uniform float rugosidad = 0.95;
uniform float relieve = 1.0;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(color, UV).rgb;
	vec3 c2 = texture(color, UV * 0.41 + vec2(0.13, 0.71)).rgb;
	float n = texture(ruido, mundo.xz * 0.011).r;
	float n2 = texture(ruido, mundo.xz * 0.053 + 0.5).r;
	float n3 = texture(ruido, mundo.xz * 0.31).r;
	float grano = texture(ruido, mundo.xz * 2.7).r;
	c = mix(c, c2, smoothstep(0.3, 0.7, n) * 0.55);
	c *= mix(tono_a, tono_b, smoothstep(0.25, 0.75, n2));
	c *= 1.0 - variacion * 0.5 + variacion * n;
	// hojas sueltas: zonas donde se juntan y, dentro, un grano fino que las separa
	float zona = smoothstep(0.5, 0.75, n3 * 0.55 + n2 * 0.55);
	float m = zona * smoothstep(0.52, 0.6, grano) * cantidad_manchas;
	c = mix(c, manchas * (0.6 + 0.8 * grano), m);
	ALBEDO = c * COLOR.rgb;
	// relieve sacado de la propia textura: lo oscuro se hunde (juntas, grietas, sombra entre hojas)
	vec2 px = vec2(1.0) / vec2(textureSize(color, 0));
	float h0 = dot(texture(color, UV).rgb, vec3(0.33));
	float hx = dot(texture(color, UV + vec2(px.x * 1.5, 0.0)).rgb, vec3(0.33));
	float hy = dot(texture(color, UV + vec2(0.0, px.y * 1.5)).rgb, vec3(0.33));
	NORMAL_MAP = normalize(vec3((h0 - hx) * relieve * 4.0, (hy - h0) * relieve * 4.0, 1.0)) * 0.5 + 0.5;
	ROUGHNESS = mix(rugosidad, 0.75, m * 0.5);
	SPECULAR = 0.25;
}
