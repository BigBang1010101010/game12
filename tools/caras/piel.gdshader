shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D datos : filter_linear_mipmap_anisotropic; // r brillo, g pelo, b poros
uniform sampler2D brillo : filter_linear_mipmap_anisotropic;
void fragment() {
	vec3 c = texture(foto, UV).rgb;
	vec3 d = texture(brillo, UV).rgb;
	float pelo = d.g;
	// los poros y pliegues retienen menos luz
	float cav = mix(1.0, smoothstep(0.30, 0.52, d.b), 0.45);
	ALBEDO = c * mix(0.88, 0.80, pelo);
	NORMAL_MAP = texture(relieve, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(mix(0.66, 0.42, clamp(d.r * 2.2, 0.0, 1.0)) + (0.5 - d.b) * 0.30, 0.62, pelo);
	SPECULAR = mix(0.30 * cav, 0.12, pelo);
	SSS_STRENGTH = 0.22 * (1.0 - pelo);
}
