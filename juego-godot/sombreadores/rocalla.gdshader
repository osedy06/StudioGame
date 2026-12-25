// Piedras, estalagmitas y salientes de cueva. El dibujo se pega por fuera según hacia dónde mira cada cara, en metros del mundo.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
#include "res://sombreadores/claro.gdshaderinc"
uniform sampler2D dibujo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 mundo;
varying vec3 mira;
varying float alto;
varying vec4 tono;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mira = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	alto = (mundo.y - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y);
	tono = COLOR;
}
void fragment() {
	if (!IN_SHADOW_PASS && en_claro(mundo, VERTEX, VIEW_MATRIX)) discard;
	vec3 n = abs(mira);
	vec2 u = n.y > 0.62 ? mundo.xz : n.x > n.z ? mundo.zy : mundo.xy;
	vec3 c = leer_nitido(dibujo, u / 5.12 + 0.21).rgb;
	c = mix(vec3(dot(c, vec3(0.33))), c, 0.8);
	c *= 0.95 + 0.4 * clamp(mira.y, -0.3, 1.0);
	c *= mix(0.42, 1.0, smoothstep(0.0, 0.5, alto)); // se oscurece donde toca el suelo
	ALBEDO = c * tono.rgb * 1.15;
	ROUGHNESS = mix(1.0, 0.45, smoothstep(0.05, 0.35, dot(c, vec3(0.33)))); // lo saliente, más pulido
}
