// Un dibujo tumbado sobre el agua, del revés: el reflejo de alguien. Tiembla a tiras.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
global uniform float giro_camara;
global uniform float reloj_viento;
uniform sampler2D dibujo : source_color, filter_nearest, repeat_disable;
uniform float fuerza = 0.5;
uniform vec3 tinte : source_color = vec3(0.62, 0.78, 0.78);
void vertex() {
	float c = cos(giro_camara), s = sin(giro_camara);
	VERTEX = mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)) * VERTEX;
}
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);
	float fila = floor(u.y * 34.0);
	u.x += sin(fila * 0.9 + reloj_viento * 2.4) * 0.018 * (1.2 - u.y) + sin(fila * 2.3 - reloj_viento * 1.7) * 0.008;
	vec4 t = texture(dibujo, u);
	ALBEDO = t.rgb * tinte;
	ALPHA = t.a * fuerza * step(0.0, u.x) * step(u.x, 1.0) * (0.45 + 0.55 * u.y) * (mod(fila, 5.0) < 0.5 ? 0.45 : 1.0);
}
