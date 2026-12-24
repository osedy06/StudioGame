// El color de los modelos 3D: cubitos del tamaño de los pixeles del dibujo. Con HUMO definido, se puede desvanecer.
uniform sampler3D color_cubos : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 origen;   // en pixeles
uniform float pixel = 0.02;
uniform float golpe = 0.0;
uniform vec3 aura = vec3(0.0);
varying vec3 reposo;
#ifdef HUMO
uniform float humo = 0.0;   // 0, entera · 1, desvanecida: se va deshaciendo en cubitos
#include "humo.gdshaderinc"
#endif
void vertex() { reposo = CUSTOM0.xyz; }
void fragment() {
#ifdef HUMO
	if (deshecho(floor(reposo / pixel), humo)) discard;
#endif
	vec3 p = reposo / pixel - origen;
	vec3 ancho = max(fwidth(p), vec3(1e-4));
	vec3 junta = floor(p + 0.5);
	vec3 q = junta + clamp((p - junta) / ancho, -0.5, 0.5);
	vec3 c = textureGrad(color_cubos, q / vec3(textureSize(color_cubos, 0)), dFdx(p) / vec3(textureSize(color_cubos, 0)) * 0.6, dFdy(p) / vec3(textureSize(color_cubos, 0)) * 0.6).rgb;
	ALBEDO = mix(c, vec3(1.0, 0.12, 0.06), clamp(golpe, 0.0, 0.8));
	ROUGHNESS = 1.0;
	float borde = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	EMISSION = ALBEDO * 0.10 + aura * step(0.3, borde) + vec3(0.8, 0.1, 0.05) * clamp(golpe, 0.0, 1.0);
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float k = pow(d, 0.6);
	DIFFUSE_LIGHT += mix(k, floor(k * 5.0 + 0.5) / 5.0, 0.85) * d / max(k, 0.001) * LIGHT_COLOR / PI;
}
