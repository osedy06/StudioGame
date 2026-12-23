// Rayo de luz que cae de una grieta del techo: franjas suaves que se mueven despacio.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
global uniform float giro_camara;
uniform vec3 color : source_color = vec3(0.5, 0.65, 1.0);
uniform float fuerza = 0.16;
void vertex() {
	float c = cos(giro_camara), s = sin(giro_camara);
	VERTEX = mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)) * VERTEX;
}
void fragment() {
	float ancho = mix(0.55, 1.0, UV.y);
	float x = (UV.x - 0.5) * 2.0 / ancho;
	float franja = 0.75 + 0.25 * sin(x * 9.0 + TIME * 0.35) * sin(x * 4.0 - TIME * 0.2);
	float a = smoothstep(1.0, 0.45, abs(x)) * smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.35, UV.y) * franja;
	ALBEDO = color * fuerza * a;
}
