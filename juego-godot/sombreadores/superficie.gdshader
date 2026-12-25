// Piedra, madera, tejados y paredes.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
uniform sampler2D dibujo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float fuerza_luz = 0.0;
uniform vec3 tinte : source_color = vec3(1.0);
uniform bool abre = false;               // casas: se abre un claro cuando taparían al héroe
global uniform vec3 pisa_heroe;

void fragment() {
	if (abre && !IN_SHADOW_PASS) {
		vec3 h = (VIEW_MATRIX * vec4(pisa_heroe + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
		if (VERTEX.z > h.z + 1.0) {
			float lejos = length((VERTEX.xy * (h.z / VERTEX.z) - h.xy) * vec2(1.0, 0.85));
			vec2 q = floor(FRAGCOORD.xy / 3.0);
			if (lejos < 1.5 || (lejos < 2.3 && mod(q.x + q.y, 2.0) < 0.5)) discard;
		}
	}
	ALBEDO = leer_nitido(dibujo, UV).rgb * tinte * COLOR.rgb;
	vec4 rel = texture(relieve, UV);
	NORMAL_MAP = rel.rgb;
	ROUGHNESS = rel.a;                   // crear_rugosidad.py
	EMISSION = leer_nitido(luz, UV).rgb * fuerza_luz;
}
