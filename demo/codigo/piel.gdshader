shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Piel: la luz "envuelve" la forma y se pone rojiza donde la sombra empieza, como cuando la luz
// atraviesa un poco la piel. Encima, un mosaico de detalle: poros y pliegues (relieve), manchas
// suaves y pecas (tono) y un brillo grasoso que cambia de lugar. Barato y funciona en web.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detalle : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brillo = 1.0;
uniform vec3 sangre : source_color = vec3(0.85, 0.28, 0.2);
uniform float poros = 0.55;
uniform float manchas = 1.0;

void fragment() {
	vec3 c = texture(textura, UV).rgb * brillo;
	vec4 d1 = texture(detalle, UV * 7.0);
	vec4 d2 = texture(detalle, UV * 2.3 + vec2(0.37, 0.61));
	// un poco mas de color en zonas claras para que no se vea gris
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 0.94) * vec3(1.0, 0.985, 0.975);
	// manchas: mas rojizo en unas zonas, mas palido en otras; pecas y poros un poco oscuros
	float m = (d2.a - 0.5) * manchas;
	c *= 1.0 + m * 0.12 + (d1.a - 0.5) * 0.10;
	c = mix(c, c * vec3(1.08, 0.9, 0.88), clamp(m * 1.2, 0.0, 0.15));
	ALBEDO = c;
	NORMAL_MAP = d1.rgb;
	NORMAL_MAP_DEPTH = poros;
	ROUGHNESS = clamp(0.5 - m * 0.25 + (0.5 - d1.a) * 0.2, 0.32, 0.75);
	SPECULAR = 0.38;
	RIM = 0.22;
	RIM_TINT = 0.65;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float envuelve = clamp((ndl + 0.35) / 1.35, 0.0, 1.0);
	float borde = clamp(1.0 - abs(ndl - 0.05) * 3.0, 0.0, 1.0);
	vec3 d = vec3(envuelve) + sangre * borde * 0.25;
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float brillo_piel = mix(12.0, 70.0, 1.0 - ROUGHNESS);
	float s = pow(nh, brillo_piel) * (0.08 + (1.0 - ROUGHNESS) * 0.22) * step(0.0, ndl);
	SPECULAR_LIGHT += s * ATTENUATION * LIGHT_COLOR;
}
