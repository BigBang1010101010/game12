shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic;
varying vec3 fuera;
void vertex() { fuera = normalize(VERTEX - vec3(0.0, 0.0, 0.0)); }
void fragment() {
	vec4 c = texture(foto, UV);
	ALBEDO = c.rgb * 0.95;
	ALPHA = c.a;
	ROUGHNESS = 0.62;
	SPECULAR = 0.08;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
