// La línea oscura de la Reina, que se deshace con ella.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grosor = 0.018;
uniform float pixel = 0.0125;
uniform float humo = 0.0;
varying vec3 reposo;
#include "humo.gdshaderinc"
void vertex() { reposo = CUSTOM0.xyz; VERTEX += NORMAL * grosor * COLOR.r; }
void fragment() {
	if (deshecho(floor(reposo / pixel), humo)) discard;
	ALBEDO = vec3(0.016, 0.006, 0.008);
}
