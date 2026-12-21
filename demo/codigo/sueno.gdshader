shader_type canvas_item;
// Lo que ves de chico o antes de nacer: bordes que se deshacen, calor, grano y viñeta
uniform float sueno = 0.6;
uniform float vineta = 0.55;
uniform vec3 calor : source_color = vec3(1.0, 0.92, 0.82);
uniform float blanco = 0.0;
uniform float tiempo_grano = 0.0;
uniform float contraste = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c * vec2(1.6, 1.0));
	float k = smoothstep(0.18, 0.75, r) * sueno;
	vec2 px = TEXTURE_PIXEL_SIZE * (1.0 + 9.0 * k);
	vec3 s = texture(TEXTURE, UV).rgb * 0.2;
	s += (texture(TEXTURE, UV + vec2(px.x, 0)).rgb + texture(TEXTURE, UV - vec2(px.x, 0)).rgb + texture(TEXTURE, UV + vec2(0, px.y)).rgb + texture(TEXTURE, UV - vec2(0, px.y)).rgb) * 0.12;
	s += (texture(TEXTURE, UV + px * 2.0).rgb + texture(TEXTURE, UV - px * 2.0).rgb + texture(TEXTURE, UV + vec2(px.x, -px.y) * 2.0).rgb + texture(TEXTURE, UV + vec2(-px.x, px.y) * 2.0).rgb) * 0.08;
	vec3 o = texture(TEXTURE, UV).rgb;
	vec3 col = mix(o, s, clamp(k * 1.6, 0.0, 1.0));
	// halo suave en lo claro
	vec3 b = (texture(TEXTURE, UV + vec2(0.006, 0.0)).rgb + texture(TEXTURE, UV - vec2(0.006, 0.0)).rgb + texture(TEXTURE, UV + vec2(0.0, 0.01)).rgb + texture(TEXTURE, UV - vec2(0.0, 0.01)).rgb) * 0.25;
	col += max(b - 0.62, 0.0) * 0.9 * sueno;
	col = (col - 0.5) * contraste + 0.5;
	col *= calor;
	col *= 1.0 - vineta * smoothstep(0.35, 0.95, r);
	col += (h(UV * 913.0 + tiempo_grano) - 0.5) * 0.035;
	COLOR = vec4(mix(col, vec3(1.0, 0.98, 0.95), blanco), 1.0);
}
