// Agua que corre: el dibujo avanza a saltos de un pixel y hay espuma donde toca la orilla.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
global uniform float reloj_viento;
uniform sampler2D dibujo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hondo : hint_depth_texture, filter_nearest;
uniform vec2 corriente = vec2(0.0, 0.55);
varying vec3 mundo;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = mundo.xz;
	vec2 pasa = floor(corriente * reloj_viento * 24.0) / 24.0;
	vec3 a = leer_nitido(dibujo, (q - pasa) / 2.9).rgb;
	vec3 b = leer_nitido(dibujo, (q.yx * vec2(1.0, -1.0) - pasa.yx * 0.6) / 4.1).rgb;
	vec3 c = max(a, b * 0.95) * vec3(0.85, 1.05, 1.1);
	float z = texture(hondo, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float falta = VERTEX.z - v.z / v.w;
	vec2 g = floor(q * 12.0);
	float ola = 0.30 + 0.16 * sin(reloj_viento * 1.6 + g.x * 0.21 + g.y * 0.17) + 0.16 * azar(g + floor(reloj_viento * 3.0));
	if (falta < ola) c = vec3(0.80, 0.93, 0.95);
	else if (azar(floor(q * 7.0) + floor(reloj_viento * 1.3)) > 0.994) c = vec3(0.9, 1.0, 1.0);
	ALBEDO = c;
	EMISSION = c * 0.10;
	ROUGHNESS = 1.0;
}
