shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D hojas : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec3 dato;
void vertex() {
	dato = INSTANCE_CUSTOM.rgb;
	if (dato.b < 0.5) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = smoothstep(3.0, 9.0, VERTEX.y);
		VERTEX.x += sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.2 + COLOR.a * 4.0) * 0.07 * k;
		VERTEX.z += cos(TIME * 0.9 + w.z * 0.3 + COLOR.a * 5.0) * 0.06 * k;
	}
}
void fragment() {
	vec2 u = vec2(clamp(UV.x, 0.01, 0.99) * 0.25 + dato.r, UV.y);
	vec4 c = texture(hojas, u);
	vec3 col = c.rgb * COLOR.rgb * (0.82 + 0.4 * dato.g);
	ALBEDO = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 0.90);
	// de lejos las hojas chicas se perderian al reducir la textura: se compensa para que la copa no se vacie
	vec2 tx = u * vec2(4096.0, 1024.0);
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(tx), dFdx(tx)), dot(dFdy(tx), dFdy(tx)))));
	ALPHA = c.a * (1.0 + lod * 0.28);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.62;
	SPECULAR = 0.22;
	// a contraluz la hoja se enciende
	BACKLIGHT = c.rgb * COLOR.rgb * 0.55;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
