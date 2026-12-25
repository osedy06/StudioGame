// Modelos esculpidos sobre su lámina: cada punto mira a la vista de frente, de espalda o de lado, según hacia dónde da. Con HEROE, además se tiñe.
// CUSTOM0: sitio en la textura de frente (xy) y de espalda (zw). CUSTOM1: sitio de lado (xy), cuánto es lado (z) y cuánto espalda (w).
uniform sampler2D lamina : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float golpe = 0.0;
uniform vec3 aura = vec3(0.0);
uniform float propia = 0.10;     // la luz que ya trae pintada
varying vec4 sitio_a;
varying vec4 sitio_b;
#ifdef HEROE
#include "partes_heroe.gdshaderinc"
// Lo que se tiñe: piel (rojo), pantalón (verde), botas (azul), camisa (amarillo) y ribetes (morado). En negro, el color queda como en la lámina.
uniform sampler2D zonas : filter_linear_mipmap, repeat_disable;
uniform vec3 color_piel : source_color = vec3(0.0);
uniform vec3 color_tela : source_color = vec3(0.0);
uniform vec3 color_ribete : source_color = vec3(0.0);
uniform vec3 color_pantalon : source_color = vec3(0.0);
uniform vec3 color_botas : source_color = vec3(0.0);
const float CLARO_PIEL = 0.55;
const float CLARO_TELA = 0.115;
const float CLARO_RIBETE = 0.36;
const float CLARO_PANTALON = 0.045;
const float CLARO_BOTAS = 0.055;
vec3 tinte(vec3 c, vec3 color, float claro, float k) { // "claro": lo que brilla de normal esa zona en la lámina
	return mix(c, color * min(dot(c, vec3(0.3, 0.5, 0.2)) / claro, 1.35), k * step(0.001, color.r + color.g + color.b));
}
vec3 tenir(vec3 c, vec3 z) {
	float camisa = min(z.r, z.g);
	float ribete = min(z.r, z.b);
	vec3 o = tinte(c, color_tela, CLARO_TELA, camisa);
	o = tinte(o, color_ribete, CLARO_RIBETE, ribete);
	o = tinte(o, color_piel, CLARO_PIEL, max(z.r - camisa - ribete, 0.0));
	o = tinte(o, color_pantalon, CLARO_PANTALON, max(z.g - camisa, 0.0));
	return tinte(o, color_botas, CLARO_BOTAS, max(z.b - ribete, 0.0));
}
#endif
void vertex() {
	sitio_a = CUSTOM0;
	sitio_b = CUSTOM1;
#ifdef HEROE
	parte = UV2.y;
#endif
}
void fragment() {
#ifdef HEROE
	if (quitada(parte)) discard;
#endif
	vec3 frente = texture(lamina, sitio_a.xy).rgb;
	vec3 atras = texture(lamina, sitio_a.zw).rgb;
	vec3 lado = texture(lamina, sitio_b.xy).rgb;
	vec3 c = mix(mix(frente, atras, sitio_b.w), lado, sitio_b.z);
#ifdef HEROE
	c = tenir(c, mix(mix(texture(zonas, sitio_a.xy).rgb, texture(zonas, sitio_a.zw).rgb, sitio_b.w), texture(zonas, sitio_b.xy).rgb, sitio_b.z));
#endif
	ALBEDO = mix(c, vec3(1.0, 0.12, 0.06), clamp(golpe, 0.0, 0.8));
	ROUGHNESS = 1.0;
	float borde = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	EMISSION = ALBEDO * propia + aura * step(0.3, borde) + vec3(0.8, 0.1, 0.05) * clamp(golpe, 0.0, 1.0);
}
#include "luz_tinta.gdshaderinc"
