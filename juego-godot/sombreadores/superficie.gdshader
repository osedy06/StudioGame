// Piedra, madera, tejados y paredes.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
uniform sampler2D dibujo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float fuerza_luz = 0.0;
uniform vec3 tinte : source_color = vec3(1.0);

void fragment() {
	ALBEDO = leer_nitido(dibujo, UV).rgb * tinte * COLOR.rgb;
	NORMAL_MAP = texture(relieve, UV).rgb;
	ROUGHNESS = 1.0;
	EMISSION = leer_nitido(luz, UV).rgb * fuerza_luz;
}
