// La línea por donde pasa el espejo de la sala: un hilo de luz fría en el suelo.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float fuerza = 0.0;
uniform float doble = 0.0;
uniform vec2 tam = vec2(20.0, 1.2);
// un hilo fino con un halo tenue
float brillo(float d) { return smoothstep(0.030, 0.018, abs(d)) + 0.18 * smoothstep(0.16, 0.0, abs(d)); }
void fragment() {
	vec2 p = (UV - 0.5) * tam;
	float hilo = brillo(p.y) + doble * 0.5 * brillo(p.y - 0.30 * sin(TIME * 1.7));
	float late = 0.55 + 0.45 * sin(p.x * 1.9 - TIME * 1.6) * sin(p.x * 0.7 + TIME);
	ALBEDO = vec3(0.35, 0.75, 1.0) * hilo * late * fuerza * smoothstep(tam.x * 0.5, tam.x * 0.5 - 2.0, abs(p.x));
}
