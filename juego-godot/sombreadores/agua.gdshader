// Agua que corre: el dibujo avanza a saltos de un pixel y hay espuma donde toca la orilla.
// Donde cubre poco se ve el fondo, con la red de luz (cáusticas) que baila sobre él.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
global uniform float reloj_viento;
uniform sampler2D dibujo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hondo : hint_depth_texture, filter_nearest;
uniform sampler2D pantalla : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 corriente = vec2(0.0, 0.55);
varying vec3 mundo;
#include "res://sombreadores/ruido.gdshaderinc"
#include "res://sombreadores/espejo.gdshaderinc"
float caustica(vec2 p, float t) {       // dos redes que se cruzan: solo brilla donde coinciden
	float a = 1.0 - abs(nube(p * 1.5 + vec2(t, t * 0.6)) * 2.0 - 1.0);
	float b = 1.0 - abs(nube(p.yx * 1.9 - vec2(t * 0.8, t * 0.5) + 9.0) * 2.0 - 1.0);
	return pow(min(a, b), 5.0);
}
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
	vec3 fondo = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	float cubre = mundo.y - fondo.y;
	float claro = exp(-max(cubre, 0.0) * 0.8) * 0.8;
	vec2 g = floor(q * 12.0);
	float ola = 0.30 + 0.16 * sin(reloj_viento * 1.6 + g.x * 0.21 + g.y * 0.17) + 0.16 * azar(g + floor(reloj_viento * 3.0));
	bool blanco = falta < ola || azar(floor(q * 7.0) + floor(reloj_viento * 1.3)) > 0.994;
	if (blanco) c = falta < ola ? vec3(0.80, 0.93, 0.95) : vec3(0.9, 1.0, 1.0);
	float dentro = blanco ? 0.0 : claro;
	float red = caustica(floor((fondo.xz + fondo.y * 0.5) * 16.0) / 16.0, reloj_viento * 0.35);
	vec3 bajo = texture(pantalla, SCREEN_UV).rgb * (vec3(0.50, 0.82, 0.86) + vec3(1.6, 2.2, 2.0) * red);
	vec2 onda = vec2(nube(g * 0.16 + reloj_viento * 0.7), nube(g * 0.16 + 40.0 - reloj_viento * 0.6)) - 0.5;
	vec4 r = reflejo_plano(SCREEN_UV, onda * vec2(0.022, 0.03), dot(NORMAL, VIEW));
	r.a *= blanco ? 0.0 : 1.0;
	ALBEDO = c * (1.0 - dentro) * (1.0 - r.a);
	EMISSION = mix(c * 0.10 * (1.0 - dentro) + bajo * dentro, r.rgb, r.a);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(onda.x, 0.0, onda.y, 0.0)).xyz * 0.5);
	ROUGHNESS = blanco ? 1.0 : 0.22;
}
