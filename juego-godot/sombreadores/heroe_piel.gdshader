// Los vecinos modelados con fórmulas: el color son cubitos del tamaño de los pixeles del dibujo, con bordes siempre nítidos.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#define CARA
#include "piel_cubos.gdshaderinc"
