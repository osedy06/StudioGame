// Suelo de una zona: un plano visto desde arriba decide dónde hay empedrado (rojo), hierba (verde) o tierra (azul).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
uniform sampler2D plano : filter_nearest, repeat_disable;
uniform vec2 plano_origen = vec2(-22.0, -21.0);
uniform vec2 plano_tamano = vec2(44.0, 38.0);
uniform sampler2D empedrado : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D empedrado_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hierba : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hierba_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metros_empedrado = 2.75;
varying vec3 mundo;

#include "res://sombreadores/ruido.gdshaderinc"
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = mundo.xz;
	vec3 zona = texture(plano, (q - plano_origen) / plano_tamano).rgb;
	vec2 ue = q / metros_empedrado, uh = q / 5.12, ut = q / 5.12 + 0.37;
	vec3 ce = leer_nitido(empedrado, ue).rgb, ch = leer_nitido(hierba, uh).rgb, ct = leer_nitido(tierra, ut).rgb;
	vec4 re = texture(empedrado_relieve, ue), rh = texture(hierba_relieve, uh);
	vec3 c = zona.r > 0.5 ? ce : zona.b > 0.5 ? ct : ch * (zona.g < 0.6 ? 0.5 : 1.0);
	// manchas grandes a escalones, para que el dibujo no se note repetido
	vec2 g = floor(q * 16.0) / 16.0;
	float m = floor((nube(g * 0.35) * 0.6 + nube(g * 0.9 + 9.0) * 0.4) * 6.0) / 6.0;
	ALBEDO = c * mix(vec3(0.74, 0.70, 0.84), vec3(1.12, 1.06, 0.96), m);
	vec4 nor = zona.r > 0.5 ? re : zona.b > 0.5 ? vec4(0.5, 0.5, 1.0, 1.0) : rh;
	NORMAL_MAP = nor.rgb;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = nor.a;
}
