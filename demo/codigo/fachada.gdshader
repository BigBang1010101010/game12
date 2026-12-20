shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D luz : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float noche = 0.0;
void fragment() {
	vec3 c = texture(color, UV).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.84);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(relieve, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	// COLOR.a es un numero al azar por ventana: decide si esta encendida
	float on = step(COLOR.a, 0.48) * smoothstep(0.15, 0.6, noche);
	EMISSION = texture(luz, UV).rgb * on * (0.55 + COLOR.a);
}
