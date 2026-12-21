shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Vitral: la luz del dia atraviesa el vidrio. brillo baja de noche.
uniform sampler2D vidrio : source_color, filter_linear_mipmap_anisotropic;
uniform float brillo = 1.2;
void fragment() {
	vec4 c = texture(vidrio, UV);
	ALBEDO = c.rgb * brillo;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
