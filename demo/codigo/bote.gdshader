shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Casco, remos y herrajes del bote: un color (o la franja pintada) con su brillo y su laca.
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 tono : source_color = vec3(1.0);
uniform float rugoso = 0.45;
uniform float metal = 0.0;
uniform float laca = 0.0;
void fragment() {
	ALBEDO = texture(foto, UV).rgb * tono;
	ROUGHNESS = rugoso;
	METALLIC = metal;
	SPECULAR = 0.5;
	CLEARCOAT = laca;
	CLEARCOAT_ROUGHNESS = 0.08;
}
