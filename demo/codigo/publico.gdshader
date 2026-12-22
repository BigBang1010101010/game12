shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Publico lejano: fotos de la misma gente del juego, siempre de cara a la camara; cada quien se mueve a su ritmo.
uniform sampler2D gente : source_color, filter_linear_mipmap;
uniform float animo = 0.0;
varying vec2 celda;
varying flat float tono;
void vertex() {
	float q = INSTANCE_CUSTOM.x;
	celda = vec2(mod(floor(q * 16.0), 8.0), floor(q * 2.0));
	tono = INSTANCE_CUSTOM.y;
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float t = TIME * (1.6 + tono * 1.4) + tono * 40.0;
	float salta = animo * max(0.0, sin(t * 3.0)) * 0.16;
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float inc = sin(t) * 0.018 * (0.4 + VERTEX.y);
	vec3 m = c + lado * (VERTEX.x + inc) + vec3(0.0, VERTEX.y + salta, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(m, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 0.7, 0.0, 0.0)).xyz + (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[2].xyz * 0.7, 0.0)).xyz);
}
void fragment() {
	vec4 c = texture(gente, (celda + UV) / vec2(8.0, 2.0));
	ALBEDO = c.rgb * (0.82 + tono * 0.3);
	EMISSION = c.rgb * 0.10;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
