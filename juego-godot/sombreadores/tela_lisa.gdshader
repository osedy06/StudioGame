// Ropa cosida de los trajes (capucha, manto, cuello): el color de cada punto, con la luz de las láminas.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	EMISSION = ALBEDO * 0.10;
	ROUGHNESS = 1.0;
}
#include "luz_tinta.gdshaderinc"
