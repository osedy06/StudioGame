// Onda de choque: una cresta de fuego con lenguas. UV.x da la vuelta al círculo; UV.y va de la cola (0) a la punta (0.67) y al pie (1).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://sombreadores/pincel.gdshaderinc"
uniform bool agua = false;             // en vez de fuego, espuma
uniform float vueltas = 60.0;         // lenguas en todo el círculo
void fragment() {
	float v = UV.y < 0.667 ? UV.y * 1.5 : (1.0 - UV.y) * 3.0;            // 0 abajo, 1 en la cresta
	float a = UV.x * vueltas;
	float lengua = nube_p(vec2(a, TIME * 5.0)) * 0.55 + nube_p(vec2(a * 2.3 + 5.0, v * 1.2 - TIME * 8.0)) * 0.45;
	lengua = smoothstep(0.15, 0.85, lengua);
	float queda = 1.08 - v - lengua * 0.85;
	float f = borde(queda) * smoothstep(0.0, 0.22, v);
	if (f < 0.01) discard;
	vec3 c = mix(vec3(0.75, 0.06, 0.02), vec3(1.6, 0.45, 0.06), smoothstep(0.04, 0.16, queda));
	ALBEDO = mix(c, vec3(1.9, 1.35, 0.45), smoothstep(0.24, 0.42, queda) * smoothstep(0.20, 0.5, v));
	if (agua) ALBEDO = mix(mix(vec3(0.10, 0.30, 0.36), vec3(0.32, 0.62, 0.66), smoothstep(0.04, 0.2, queda)), vec3(0.92, 1.08, 1.08), smoothstep(0.24, 0.5, queda) * smoothstep(0.35, 0.75, v));
	ALPHA = f;
}
