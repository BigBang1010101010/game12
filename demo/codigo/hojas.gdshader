shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D hojas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform float nieve;
global uniform float follaje;
global uniform float verde;
varying flat vec3 dato;
varying vec3 lugar;
void vertex() {
	dato = INSTANCE_CUSTOM.rgb;
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (dato.b < 0.5) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = smoothstep(3.0, 9.0, VERTEX.y);
		VERTEX.x += sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.2 + COLOR.a * 4.0) * 0.07 * k;
		VERTEX.z += cos(TIME * 0.9 + w.z * 0.3 + COLOR.a * 5.0) * 0.06 * k;
	}
}
void fragment() {
	vec2 u = vec2(clamp(UV.x, 0.01, 0.99) * 0.25 + dato.r, UV.y);
	vec4 c = texture(hojas, u, -0.7);   // un poco mas nitida: la hoja debe leerse como hoja
	vec3 col = c.rgb * COLOR.rgb * (0.92 + 0.35 * dato.g);
	ALBEDO = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 0.90);
	// primavera y verano: la hoja verde se come el rojo; cada arbol con su tono
	vec3 vd = vec3(0.21, 0.31, 0.045) * (0.5 + 1.5 * dot(c.rgb, vec3(0.5))) * (0.8 + 0.5 * dato.g);
	ALBEDO = mix(ALBEDO, vd, verde);
	// se van cayendo por ramas completas
	vec3 id = floor(lugar * 1.6);
	float r1 = fract(sin(dot(id, vec3(12.99, 78.23, 37.72))) * 43758.5);
	float al = c.a;
	bool pelada = r1 > follaje;
	if (pelada) {
		// queda la varita: un tallo y sus ramas finas, dibujados aqui mismo
		vec2 q = vec2(UV.x - 0.5 + 0.03 * sin(UV.y * 9.0 + dato.r * 20.0), UV.y);
		float ax = abs(q.x);
		float paso = 0.17;
		float v = q.y + ax * 1.05 + (q.x > 0.0 ? 0.08 : 0.0);
		float f = abs(fract(v / paso) - 0.5) * paso * 0.7;
		float v2 = q.y - ax * 0.35 + 0.05;
		float f2 = abs(fract(v2 / 0.085) - 0.5) * 0.085;
		float px = max(length(fwidth(UV)) * 0.5, 0.0001);
		float g = 0.0075;
		float dentro = step(ax, 0.40 * smoothstep(0.02, 0.35, UV.y) + 0.03);
		float d = min(ax * 0.75, dentro > 0.5 ? f : 1.0);
		d = min(d, dentro > 0.5 && ax > 0.12 ? f2 + 0.004 : 1.0);
		float hay = step(d, max(g, px)) * min(1.0, g / px * 1.3);
		al = step(fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5), hay);
		ALBEDO = mix(vec3(0.085, 0.066, 0.052), vec3(0.42, 0.44, 0.48), nieve * 0.45 * step(0.55, fract(UV.y * 7.0 + dato.g * 3.0)));
	}
	ALPHA = al;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.62;
	SPECULAR = 0.22;
	// a contraluz la hoja se enciende
	BACKLIGHT = mix(c.rgb * (0.35 + 0.65 * COLOR.rgb), vd, verde) * 0.68 * (pelada ? 0.0 : 1.0);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
