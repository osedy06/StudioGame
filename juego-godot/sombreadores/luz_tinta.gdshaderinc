// La luz de los modelos con acabado de lámina.
#include "res://sombreadores/borde_luz.gdshaderinc"
void light() {                    // dos tonos con el paso suave, como la tinta de la lámina
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += mix(0.40, 0.70, smoothstep(0.44, 0.56, d)) * mix(0.35, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += borde_luz(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI;
}
