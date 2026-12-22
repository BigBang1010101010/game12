shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tinte = vec3(1.0);
instance uniform float gorro : instance_index(1) = 0.0;
void fragment() {
	vec4 c = texture(foto, UV);
	ALBEDO = c.rgb * tinte * 0.85;
	ALPHA = c.a * (gorro > 0.0 ? 0.0 : 1.0);
	ROUGHNESS = 0.58;
	SPECULAR = 0.12;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
