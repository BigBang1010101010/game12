shader_type spatial;
render_mode cull_disabled;
// Hojas caidas con volumen alrededor de la camara: siguen a la camara como el pasto y se juntan bajo los arboles.
uniform sampler2D altura : filter_linear, repeat_disable;
uniform sampler2D donde_hojas : filter_linear, repeat_disable;
uniform sampler2D orilla : filter_linear, repeat_disable;
uniform sampler2D sueltas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 marco = vec4(-520.0, -560.0, 1120.0, 990.0);
global uniform float hojarasca;
uniform float lado = 18.0;
varying flat vec2 cual;
void vertex() {
	vec2 cam = INV_VIEW_MATRIX[3].xz;
	vec2 base = INSTANCE_CUSTOM.xy * lado;
	vec2 c = base + lado * floor((cam - base) / lado + 0.5);
	vec2 u = (c - marco.xy) / marco.zw;
	float hj = textureLod(donde_hojas, u, 0.0).r;
	float sd = textureLod(orilla, u, 0.0).r;
	float d = distance(c, cam);
	float hay = step(INSTANCE_CUSTOM.w, (0.05 + hj * 0.95) * hojarasca - 0.001) * (1.0 - smoothstep(lado * 0.36, lado * 0.49, d));
	vec3 v = VERTEX * mix(0.75, 1.2, fract(INSTANCE_CUSTOM.w * 37.0));
	float g = INSTANCE_CUSTOM.z * 6.283;
	// ladeada, como cae: unas de canto sobre el pasto
	float inc = (fract(INSTANCE_CUSTOM.z * 91.0) - 0.5) * (sd > 0.5 ? 1.5 : 0.35);
	v = vec3(v.x, v.y * cos(inc) - v.z * sin(inc), v.y * sin(inc) + v.z * cos(inc));
	v.xz = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * v.xz;
	float h = max(textureLod(altura, (c - marco.xy + 0.5) / marco.zw, 0.0).r, 0.05);
	VERTEX = vec3(c.x, h + (sd > 0.5 ? 0.035 : 0.014), c.y) + v * hay;
	if (hay < 0.05) { VERTEX = vec3(cam.x, -5.0, cam.y); }
	NORMAL = normalize(vec3(sin(g) * inc * 0.5, 1.0, cos(g) * inc * 0.5));
	cual = vec2(floor(fract(INSTANCE_CUSTOM.w * 13.7) * 3.99), 0.6 + 0.5 * fract(INSTANCE_CUSTOM.z * 53.0));
}
void fragment() {
	vec4 t = texture(sueltas, vec2((clamp(UV.x, 0.01, 0.99) + cual.x) * 0.25, UV.y));
	ALBEDO = t.rgb * cual.y;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.7;
	BACKLIGHT = t.rgb * 0.25;
	if (!FRONT_FACING) { NORMAL = -NORMAL; ALBEDO *= 0.8; }
}
