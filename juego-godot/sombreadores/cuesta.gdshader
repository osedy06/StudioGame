// Cuestas: camino en medio, orilla de hierba (o roca) y talud a los lados. Usa el mismo dibujo por metro que terreno.gdshader para que no se note la unión.
// UV: metros desde el eje y cuesta arriba. COLOR.r: metros bajo el borde / 4. COLOR.g: 1 donde el camino se deshilacha sobre el suelo.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
uniform sampler2D camino : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D camino_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orilla : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orilla_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D talud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D talud_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 metros_talud = vec2(1.5, 1.35);
uniform float corrido = 0.37;
uniform float medio = 2.0;
uniform bool cueva = false;
varying vec3 mundo;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = mundo.xz;
	vec2 g = floor(q * 16.0) / 16.0;
	float roto = (nube(g * 1.1) - 0.5) * 0.75 + (nube(g * 3.3 + 7.0) - 0.5) * 0.4;
	float baja = COLOR.r * 4.0;
	float dentro = medio - 0.3 - abs(floor(UV.x * 16.0) / 16.0) + roto; // > 0: camino pisado
	vec2 ut = q / 5.12 + corrido, uh = q / 5.12;
	vec3 col, nor;
	if (COLOR.g > 0.5) { // la punta del camino acaba a mordiscos
		if (dentro < 0.0 || nube(g * 1.7 + 40.0) < 0.12) discard;
	}
	if (dentro >= 0.0 && baja < 0.02) {
		col = leer_nitido(camino, ut).rgb; nor = texture(camino_relieve, ut).rgb;
	} else if (baja < (cueva ? 0.0 : 0.3 + roto * 0.45)) {
		float giro = floor(nube(g * 0.45 + 17.0) * 7.0);
		if (!cueva) { if (mod(giro, 2.0) > 0.5) uh = uh.yx; uh += vec2(giro * 0.37, giro * 0.61); }
		col = leer_nitido(orilla, uh).rgb * (cueva ? 1.0 : (dentro > -0.13 || baja > 0.2 + roto * 0.45 ? 0.55 : 1.0));
		nor = texture(orilla_relieve, uh).rgb;
	} else {
		vec2 ur = vec2(UV.y, baja) / metros_talud;
		col = leer_nitido(talud, ur).rgb * mix(0.72, 1.0, smoothstep(0.2, 0.8, baja)); nor = texture(talud_relieve, ur).rgb;
	}
	float m = floor((nube(g * 0.35) * 0.6 + nube(g * 0.9 + 9.0) * 0.4) * 6.0) / 6.0;
	ALBEDO = col * mix(vec3(0.74, 0.70, 0.84), vec3(1.12, 1.06, 0.96), m);
	NORMAL_MAP = nor;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = 1.0;
}
