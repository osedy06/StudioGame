// La línea por donde pasa el espejo de la sala: un hilo de luz fría en el suelo.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float fuerza = 0.0;
uniform float doble = 0.0;
uniform vec2 tam = vec2(20.0, 1.2);
void fragment() {
	vec2 p = (floor(UV * tam * 40.0) + 0.5) / 40.0 - tam * 0.5;
	float hilo = step(abs(p.y), 0.026) + doble * 0.5 * step(abs(p.y - 0.30 * sin(TIME * 1.7)), 0.026);
	float late = 0.55 + 0.45 * sin(p.x * 1.9 - TIME * 1.6) * sin(p.x * 0.7 + TIME);
	ALBEDO = vec3(0.35, 0.75, 1.0) * hilo * floor(late * 5.0 + 0.5) / 5.0 * fuerza * smoothstep(tam.x * 0.5, tam.x * 0.5 - 2.0, abs(p.x));
}
