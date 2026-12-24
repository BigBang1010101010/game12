shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.9, 0.85, 0.8);
uniform float fuerza = 0.42;
varying vec3 mundo;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = vec2(mundo.z + mundo.x, mundo.y * 3.0);
	float a = texture(ruido, p / 46.0 + vec2(TIME * 0.006, 0.0)).r;
	float b = texture(ruido, p / 17.0 - vec2(TIME * 0.010, 0.1)).r;
	float h = 1.0 - UV.y;
	float forma = smoothstep(0.0, 0.10, h) * pow(1.0 - h, 1.6);
	float orilla = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	ALBEDO = color * 0.95;
	ALPHA = clamp(forma * orilla * smoothstep(0.30, 0.85, a * 0.65 + b * 0.45) * fuerza, 0.0, 1.0);
}
