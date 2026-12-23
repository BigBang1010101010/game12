shader_type spatial;
render_mode cull_disabled;
// Pasto de verdad alrededor de la camara: las matas se reacomodan solas para seguirla, y solo nacen donde
// la mascara dice pasto. Se mecen con el viento y se acuestan un poco donde hay hojarasca.
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform sampler2D altura : filter_linear, repeat_disable;
uniform sampler2D donde_hojas : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec4 marco = vec4(-520.0, -560.0, 1120.0, 990.0);
uniform sampler2D pasto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D oclusion : filter_linear, repeat_disable;
uniform vec3 pasto_a : source_color = vec3(1.0);
uniform vec3 pasto_b : source_color = vec3(1.0);
uniform float lado = 24.0;
global uniform float nieve;
global uniform float hojarasca;
global uniform float verde;
varying float punta;
varying vec3 tono;
varying float sombra;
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
	NORMAL = normalize(vec3(NORMAL.x * 0.05, 1.0, NORMAL.z * 0.05));
	punta = UV.y;
	// el mismo color que el suelo de donde sale: asi no se ve donde termina el pasto 3D
	float g1 = textureLod(ruido, c * 0.011, 0.0).r;
	float g2 = textureLod(ruido, c * 0.047 + 0.5, 0.0).r;
	tono = textureLod(pasto, c / 2.2, 4.0).rgb * mix(pasto_a, pasto_b, smoothstep(0.3, 0.7, g2)) * (0.84 + 0.32 * g1);
	tono *= mix(vec3(1.0), vec3(1.12, 1.0, 0.80), smoothstep(0.55, 0.8, g1) * 0.5);
	tono *= mix(vec3(0.86, 0.92, 0.80), vec3(1.16, 1.08, 1.0), INSTANCE_CUSTOM.w);
	vec4 oc = textureLod(oclusion, u, 0.0);
	sombra = oc.r * (1.0 - 0.42 * oc.g);
}
void fragment() {
	ALBEDO = mix(tono * mix(vec3(1.0), vec3(0.72, 1.12, 0.62), verde), vec3(0.45, 0.44, 0.38), nieve * 0.6) * mix(0.50, 1.28, punta);
	AO = clamp(sombra * mix(0.55, 1.1, punta), 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.18;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = tono * 0.22 * punta;
	if (!FRONT_FACING) { NORMAL = -NORMAL; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
}
