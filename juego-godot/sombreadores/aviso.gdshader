// Marca roja en el suelo: avisa de dónde va a caer un ataque. Brasa pintada, con el borde limpio.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://sombreadores/pincel.gdshaderinc"
uniform float avance = 0.0;
uniform bool redondo = false;
uniform float largo = 10.0;
void fragment() {
	float raya, relleno, viva;
	if (redondo) {
		vec2 q = UV - 0.5;
		float l = length(q) * 2.0, a = atan(q.y, q.x) / TAU, roto = (nube_p(vec2(a * 40.0, 3.0)) - 0.5) * 0.02;
		raya = borde(0.030 - abs(l - 0.955 + roto));
		float cierra = borde(0.026 - abs(l - avance * 0.955 + roto));
		viva = max(raya, cierra);
		float remolino = smoothstep(0.45, 0.75, nube_p(vec2(cos((a + l * 0.35) * TAU), sin((a + l * 0.35) * TAU)) * 3.0 + avance * 1.5));
		relleno = borde(avance * 0.955 - l) * (0.22 + 0.40 * remolino) * smoothstep(0.0, 0.9, l);
	} else {
		float x = UV.x * largo, e = abs(UV.y - 0.5) * 2.0, roto = (nube_p(vec2(x * 5.0, UV.y * 2.0)) - 0.5) * 0.05;
		if (UV.x > avance * 1.7) discard;
		raya = borde(0.045 - abs(e - 0.93 + roto));
		float ch = fract(x * 0.8 + e * 0.45 - avance * 5.0);
		viva = max(raya, borde(0.17 - abs(ch - 0.72) - e * 0.05 + roto) * borde(0.80 - e));
		relleno = 0.16 * borde(0.93 - e) * (0.6 + 0.8 * nube_p(vec2(x * 3.0, UV.y * 4.0)));
	}
	ALBEDO = mix(vec3(0.95, 0.09, 0.02), vec3(1.45, 0.20, 0.05), viva);
	ALPHA = max(viva * 0.95, relleno) * smoothstep(0.0, 0.08, avance);
	if (ALPHA < 0.01) discard;
}
