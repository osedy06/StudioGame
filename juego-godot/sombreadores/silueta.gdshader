// El héroe visto a través de un muro: silueta azul para no perderlo nunca de vista.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float giro_camara;
uniform sampler2D dibujo : source_color, filter_nearest, repeat_disable;
uniform sampler2D profundidad : hint_depth_texture, filter_nearest;
void vertex() {
	float c = cos(giro_camara), s = sin(giro_camara);
	VERTEX = inverse(mat3(MODEL_MATRIX)) * (mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)) * (mat3(MODEL_MATRIX) * VERTEX));
}
void fragment() {
	float d = texture(profundidad, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float tapado = v.z / v.w - VERTEX.z; // positivo: hay algo delante
	if (texture(dibujo, UV).a < 0.5 || tapado < 0.5) { discard; }
	ALBEDO = vec3(0.10, 0.24, 0.62);
	ALPHA = 0.7;
}
