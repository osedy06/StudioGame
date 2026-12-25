// Línea de tinta de los modelos esculpidos sobre su lámina. UV2.x la adelgaza en la cara y los dedos.
uniform float grosor = 0.005;
#ifdef HEROE
#include "partes_heroe.gdshaderinc"
#endif
void vertex() {      // de lejos engorda lo justo para no perderse
	float lejos = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	VERTEX += NORMAL * UV2.x * clamp(lejos * 0.0013, grosor, 0.016);
#ifdef HEROE
	parte = UV2.y;
#endif
}
void fragment() {
#ifdef HEROE
	if (quitada(parte)) discard;
#endif
	ALBEDO = vec3(0.020, 0.010, 0.010);
}
