// Estela de un golpe: una pincelada curva que se afila en las puntas y se deshace en hebras.
// Con "garras" son varios surcos paralelos en vez de una hoja.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://sombreadores/pincel.gdshaderinc"
uniform float avance = 0.0;
uniform float garras = 0.0;
uniform vec3 color_a = vec3(1.3, 1.4, 1.5);
uniform vec3 color_b = vec3(0.3, 0.85, 1.4);
uniform vec3 color_c = vec3(0.08, 0.3, 0.9);
void fragment() {
	float x = avance * 1.9 - UV.x;                                       // cuánto hace que pasó por aquí el filo
	float w = pow(sin(clamp(UV.x * 1.02, 0.0, 1.0) * PI), 0.8) * (1.0 - clamp(x, 0.0, 1.0) * 0.8) * min(1.0, x * 5.0 + 0.04);
	float v = (UV.y - (1.0 - w)) / max(w, 0.001);                        // 0 cola, 1 filo
	float hebra = nube_p(vec2(UV.x * 5.0, UV.y * 22.0)) * 0.65 + nube_p(vec2(UV.x * 13.0 + 4.0, UV.y * 47.0)) * 0.35;
	float forma = borde(x) * borde(UV.y - (1.0 - w) - (1.0 - v) * hebra * 0.10);
	float luz = v;
	if (garras > 0.5) {
		float g = fract(UV.y * garras), n = floor(UV.y * garras), fino = (0.40 + 0.08 * azar_p(vec2(n, 2.0))) * smoothstep(0.0, 0.25, UV.x + n * 0.02) * smoothstep(1.02, 0.7, UV.x + n * 0.03);
		float d = abs(g - 0.5);
		forma *= borde(fino * (1.0 - clamp(x, 0.0, 1.0) * 0.55) - d);
		luz = 1.0 - d / 0.42;
	}
	forma *= borde(hebra - (x - 0.45) * 1.5);
	if (forma < 0.01) discard;
	vec3 c = mix(color_c, color_b, smoothstep(0.10, 0.45, luz + (hebra - 0.5) * 0.35));
	c = mix(c, color_a, smoothstep(0.62, 0.80, luz + (hebra - 0.5) * 0.25));
	ALBEDO = mix(c, color_a, smoothstep(0.10, 0.0, x));
	ALPHA = forma * mix(0.55, 1.0, smoothstep(0.0, 0.5, luz)) * (1.0 - smoothstep(0.8, 1.05, x));
}
