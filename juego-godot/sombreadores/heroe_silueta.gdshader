// El héroe visto a través de un muro: silueta azul para no perderlo nunca de vista.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D profundidad : hint_depth_texture, filter_nearest;
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(profundidad, SCREEN_UV).r, 1.0);
	if (v.z / v.w - VERTEX.z < 0.9) { discard; }
	ALBEDO = vec3(0.10, 0.24, 0.62);
	ALPHA = 0.7;
}
