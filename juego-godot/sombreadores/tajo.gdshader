// Estela de un golpe: una cinta curva en 3D con bandas de color duras.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float avance = 0.0;
uniform vec3 color_a = vec3(1.3, 1.4, 1.5);
uniform vec3 color_b = vec3(0.3, 0.85, 1.4);
uniform vec3 color_c = vec3(0.08, 0.3, 0.9);
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
void fragment() {
	vec2 q = vec2(floor(UV.x * 46.0) / 46.0, floor(UV.y * 9.0) / 9.0);
	float x = avance * 1.9 - q.x;
	float w = sin(clamp(q.x * 1.05, 0.0, 1.0) * PI) * (1.0 - x * 0.75) * min(1.0, x * 6.0 + 0.06);
	if (x < 0.0 || x > 1.05 || q.y < 1.0 - w || (x > 0.55 && azar(q) < (x - 0.55) * 2.2)) discard;
	ALBEDO = x < 0.05 || q.y > 0.9 ? color_a : q.y > 0.6 ? color_b : color_c;
}
