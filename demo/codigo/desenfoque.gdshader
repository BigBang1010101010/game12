shader_type canvas_item;
// Detras de los retos: el cuarto 3D sigue ahi, desenfocado y oscurecido
uniform sampler2D pantalla : hint_screen_texture, filter_linear;
uniform vec4 tinte : source_color = vec4(0.1, 0.08, 0.07, 0.72);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 3.0;
	vec3 c = vec3(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			c += texture(pantalla, SCREEN_UV + vec2(float(x), float(y)) * px).rgb;
		}
	}
	c /= 25.0;
	COLOR = vec4(mix(c, tinte.rgb, tinte.a), 1.0);
}
