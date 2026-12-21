shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D luz : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.0;
void fragment() {
	vec3 c = texture(color, UV).rgb;
	vec3 lz = texture(luz, UV).rgb;
	// vidrio: donde el mapa de luz marca ventana; refleja el cielo y brilla con el sol
	float vidrio = smoothstep(0.12, 0.3, dot(lz, vec3(0.33)));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.95);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = mix(0.9, 0.05, vidrio);
	SPECULAR = mix(0.25, 1.0, vidrio);
	METALLIC = vidrio * 0.35;
	NORMAL_MAP = texture(relieve, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	// COLOR.a es un numero al azar por ventana: decide si esta encendida
	float on = step(COLOR.a, 0.48) * smoothstep(0.15, 0.6, noche);
	EMISSION = lz * on * (0.55 + COLOR.a);
}
