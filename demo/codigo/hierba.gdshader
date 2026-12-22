shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Pasto de verdad alrededor de la camara: las matas se reacomodan solas para seguirla, y solo nacen donde
// la mascara dice pasto. Se mecen con el viento y se acuestan un poco donde hay hojarasca.
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform sampler2D altura : filter_linear, repeat_disable;
uniform sampler2D donde_hojas : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec4 marco = vec4(-520.0, -560.0, 1120.0, 990.0);
uniform float lado = 24.0;
global uniform float nieve;
global uniform float hojarasca;
global uniform float verde;
varying float punta;
varying vec3 tono;
void vertex() {
	vec2 cam = INV_VIEW_MATRIX[3].xz;
	vec2 base = INSTANCE_CUSTOM.xy * lado;
	vec2 c = base + lado * floor((cam - base) / lado + 0.5);
	vec2 u = (c - marco.xy) / marco.zw;
	float hay = textureLod(mascara, u, 0.0).r;
	float d = distance(c, cam);
	float g = textureLod(ruido, c * 0.07, 0.0).r;
	float hj = textureLod(donde_hojas, u, 0.0).r;
	float e = step(0.5, hay) * (1.0 - smoothstep(lado * 0.33, lado * 0.49, d)) * (0.65 + 0.7 * g) * (1.0 - 0.55 * hj * hojarasca) * (1.0 - 0.72 * nieve);
	vec3 v = VERTEX;
	float cs = cos(INSTANCE_CUSTOM.z * 6.283);
	float sn = sin(INSTANCE_CUSTOM.z * 6.283);
	v.xz = mat2(vec2(cs, sn), vec2(-sn, cs)) * v.xz;
	float vi = sin(TIME * 1.7 + c.x * 0.6 + c.y * 0.4) * 0.5 + sin(TIME * 3.1 + c.x * 1.7) * 0.2;
	v.xz += vec2(0.9, 0.35) * vi * 0.025 * UV.y * UV.y;
	v *= e;
	VERTEX = vec3(c.x + v.x, textureLod(altura, (c - marco.xy + 0.5) / marco.zw, 0.0).r + v.y - 0.004, c.y + v.z);
	if (e < 0.02) { VERTEX = vec3(cam.x, -5.0, cam.y); }
	NORMAL = normalize(vec3(NORMAL.x * 0.25, 1.0, NORMAL.z * 0.25));
	punta = UV.y;
	tono = mix(vec3(0.075, 0.125, 0.022), vec3(0.15, 0.165, 0.045), smoothstep(0.35, 0.75, g + (INSTANCE_CUSTOM.w - 0.5) * 0.35));
}
void fragment() {
	ALBEDO = mix(tono * 1.55 * mix(vec3(1.0), vec3(0.8, 1.25, 0.7), verde), vec3(0.45, 0.44, 0.38), nieve * 0.6) * mix(0.45, 1.35, punta);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = tono * 0.5;
	if (!FRONT_FACING) { NORMAL = -NORMAL; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
}
