shader_type canvas_item;
// Vision de tunel: se cierran los bordes, baja el color y todo queda un poco lejos.
// Nunca llega a negro ni parpadea.
uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float fuerza = 0.0;
uniform float fundido = 0.0;
void fragment() {
	vec2 c = SCREEN_UV - vec2(0.5);
	float d = length(c * vec2(1.0, 0.86)) * 1.42;
	float borde = smoothstep(1.05 - 0.62 * fuerza, 1.25 - 0.28 * fuerza, d + 0.018 * sin(TIME * 1.1) * fuerza);
	vec3 col = textureLod(pantalla, SCREEN_UV, 0.0).rgb;
	float nubla = smoothstep(0.22, 0.75, fuerza);   // con poco estres la orilla se queda nitida
	if (nubla > 0.01) {
		vec2 paso = c * 0.012 * nubla * smoothstep(0.15, 0.9, d);
		col = (col + textureLod(pantalla, SCREEN_UV - paso, 0.0).rgb + textureLod(pantalla, SCREEN_UV - paso * 2.0, 0.0).rgb + textureLod(pantalla, SCREEN_UV + paso, 0.0).rgb) * 0.25;
	}
	float g = dot(col, vec3(0.3, 0.59, 0.11));
	// con poco estres el color se queda; se apaga cuando la tension ya es alta
	col = mix(col, vec3(g) * vec3(0.95, 0.98, 1.04), smoothstep(0.3, 1.0, fuerza) * 0.72);
	col *= 1.0 - borde * 0.9 * min(1.0, fuerza * 1.5);
	COLOR = vec4(mix(col, vec3(0.035, 0.027, 0.024), fundido), 1.0);
}
