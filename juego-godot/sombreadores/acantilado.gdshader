// Paredes del terreno: acantilado con flequillo de hierba, muro de piedra con remate o roca de cueva.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
#include "res://sombreadores/claro.gdshaderinc"
uniform sampler2D dibujo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 metros = vec2(1.5, 1.35);
uniform sampler2D remate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 metros_remate = vec2(1.6, 0.78);
uniform float alto_remate = 0.0; // 0 = sin remate
uniform vec3 tinte : source_color = vec3(1.0);
uniform bool es_hierba = false;
uniform bool cueva = false;   // bajo tierra el dibujo va seguido de arriba abajo y la pared se pierde en la oscuridad
uniform float deshace = 0.0; // paredes que no son: se caen a pedazos de pixel
varying vec3 mundo;
varying float con_remate;
varying float maciza;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	con_remate = COLOR.g;
	maciza = 1.0 - COLOR.r;
	vec3 lado = abs(NORMAL.z) >= abs(NORMAL.x) ? vec3(1, 0, 0) : vec3(0, 0, -1);
	TANGENT = lado;
	BINORMAL = vec3(0, 1, 0);
}
void fragment() {
	if (!IN_SHADOW_PASS && en_claro(mundo, VERTEX, VIEW_MATRIX)) discard;
	if (deshace > 0.0 && azar(floor(vec2(UV.x, mundo.y) * 12.0) + 3.0) < deshace) discard;
	vec2 u = (cueva ? vec2(UV.x, -mundo.y) : UV) / metros;
	vec3 c = leer_nitido(dibujo, u).rgb;
	vec2 g = floor(vec2(UV.x, mundo.y) * 16.0) / 16.0;
	float m = floor((nube(g * 0.4) * 0.6 + nube(g * 1.1 + 9.0) * 0.4) * 6.0) / 6.0;
	c *= mix(vec3(0.66, 0.62, 0.78), vec3(1.1, 1.05, 0.96), m) * tinte;
	NORMAL_MAP = texture(relieve, u).rgb;
	if (alto_remate > 0.0 && con_remate > 0.5 && UV.y < alto_remate) {
		vec2 r = vec2(UV.x / metros_remate.x, UV.y / metros_remate.y);
		vec4 f = leer_nitido(remate, r);
		if (!es_hierba || f.a > 0.5) { c = f.rgb * (es_hierba ? 0.95 : 1.05); }
		else if (UV.y < alto_remate) { c *= 0.72; }
	}
	if (cueva && con_remate > 0.5) c *= mix(0.22, 1.0, smoothstep(-0.2, 2.1, floor(UV.y * 16.0) / 16.0 + (nube(g * 0.8) - 0.5) * 1.2));
	if (cueva) { // regueros de humedad
		float r = nube(vec2(g.x * 2.3, g.y * 0.22));
		c *= r > 0.66 ? vec3(0.55, 0.62, 0.72) : r > 0.60 ? vec3(0.78, 0.82, 0.9) : vec3(1.0);
	}
	ALBEDO = c * mix(1.0, 0.14, step(0.5, maciza));
	NORMAL_MAP_DEPTH = 1.4;
	ROUGHNESS = 1.0;
}
