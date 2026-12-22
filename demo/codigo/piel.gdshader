shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Piel: la luz "envuelve" la forma y se pone rojiza donde la sombra empieza, como cuando la luz
// atraviesa un poco la piel. Encima, un mosaico de detalle: poros y pliegues (relieve), manchas
// suaves y pecas (tono) y un brillo grasoso que cambia de lugar. Barato y funciona en web.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detalle : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brillo = 1.0;
uniform vec3 tinte_piel = vec3(1.0);
uniform vec3 sangre : source_color = vec3(0.85, 0.28, 0.2);
uniform float poros = 0.55;
uniform float manchas = 1.0;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D zonas : filter_linear_mipmap;
uniform sampler2D tapa : filter_nearest;
uniform bool con_tapa = false;
uniform float arrugas = 0.5;
instance uniform vec4 cuero : source_color = vec4(0.1, 0.07, 0.05, 1.0);
instance uniform float sombra_pelo = 0.0;
instance uniform float sombra_barba = 0.0;
// uniforme deportivo pintado sobre el cuerpo (tools/uniformes.py) y gorra de nadar sobre el cuero cabelludo
uniform sampler2D uniforme : filter_nearest;
uniform bool con_uniforme = false;
instance uniform vec4 uni_a : source_color = vec4(0.5, 0.1, 0.15, 1.0);
instance uniform vec4 uni_b : source_color = vec4(0.05, 0.05, 0.06, 1.0);
instance uniform vec4 gorra : source_color = vec4(0.0);
uniform sampler2D foto_gorra : filter_linear_mipmap;
varying vec2 uni;
varying float oculto;

void vertex() {
	// lo que queda debajo de la ropa no se dibuja (UV2 dice que vertice del cuerpo es)
	oculto = con_tapa ? step(0.5, textureLod(tapa, UV2, 0.0).r) : 0.0;
	uni = vec2(0.0);
	if (con_uniforme) {
		uni = textureLod(uniforme, UV2, 0.0).rg;
		VERTEX += NORMAL * 0.0035 * smoothstep(0.5, 0.6, max(uni.r, uni.g));
	}
	if (gorra.a > 0.5) { VERTEX += NORMAL * 0.008 * smoothstep(0.5, 0.62, textureLod(foto_gorra, UV, 0.0).r); }
}

void fragment() {
	if (oculto > 0.995) { discard; }
	vec3 c = texture(textura, UV).rgb * brillo * tinte_piel;
	vec4 d1 = texture(detalle, UV * 7.0);
	vec4 d2 = texture(detalle, UV * 2.3 + vec2(0.37, 0.61));
	// un poco mas de color en zonas claras para que no se vea gris
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 0.94) * vec3(1.0, 0.985, 0.975);
	// manchas: mas rojizo en unas zonas, mas palido en otras; pecas y poros un poco oscuros
	float m = (d2.a - 0.5) * manchas;
	c *= 1.0 + m * 0.12 + (d1.a - 0.5) * 0.10;
	c = mix(c, c * vec3(1.08, 0.9, 0.88), clamp(m * 1.2, 0.0, 0.15));
	// cuero cabelludo y barba al ras: el color del pelo se transparenta en la piel
	vec2 z = texture(zonas, UV).rg;
	c = mix(c, cuero.rgb * 0.75 + c * 0.08, clamp(z.r * sombra_pelo, 0.0, 0.95));
	c = mix(c, c * (0.45 + cuero.rgb * 0.6), z.g * sombra_barba * (0.75 + d1.a * 0.5));
	ALBEDO = c;
	vec3 nr = texture(relieve, UV).rgb;
	NORMAL_MAP = vec3((nr.xy - 0.5) * arrugas + (d1.xy - 0.5) * poros + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = clamp(0.5 - m * 0.25 + (0.5 - d1.a) * 0.2, 0.32, 0.75);
	SPECULAR = 0.28;
	RIM = 0.22;
	RIM_TINT = 0.65;
	float ga = 0.0;
	if (gorra.a > 0.5) { float fg = texture(foto_gorra, UV).r; float gn = max(fwidth(fg), 0.001); ga = smoothstep(0.5 - gn, 0.5 + gn, fg); }
	float b = max(uni.r, uni.g);
	float an = max(fwidth(b), 0.001);
	float te = con_uniforme ? smoothstep(0.5 - an, 0.5 + an, b) : 0.0;
	if (te + ga > 0.0) {
		vec3 tela = uni.r > uni.g ? uni_a.rgb : uni_b.rgb;
		float ribete = 1.0 - smoothstep(0.55, 0.57, b);           // costura de la orilla
		tela = mix(tela, tela * 0.55, ribete * 0.8);
		tela = mix(tela, gorra.rgb, ga);
		te = max(te, ga);
		ALBEDO = mix(ALBEDO, tela * (0.94 + d1.a * 0.12), te);
		NORMAL_MAP = mix(NORMAL_MAP, vec3((d1.xy - 0.5) * 0.12 + 0.5, 1.0), te);
		ROUGHNESS = mix(ROUGHNESS, ga > 0.5 ? 0.38 : 0.62, te);
		RIM = mix(RIM, 0.1, te);
	}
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
	float s = pow(nh, brillo_piel) * (0.03 + (1.0 - ROUGHNESS) * 0.085) * step(0.0, ndl);
	SPECULAR_LIGHT += s * ATTENUATION * LIGHT_COLOR;
}
