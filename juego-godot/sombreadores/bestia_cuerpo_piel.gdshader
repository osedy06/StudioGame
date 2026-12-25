shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://sombreadores/piel_bestia.gdshaderinc"
// El lomo se dobla al girar y la cola se mueve sola.
uniform float curva = 0.0;
uniform float respira = 1.0;
uniform float cola = 0.0;
void doblar(inout vec3 v, inout vec3 n, vec2 uv) {
	float a = curva * v.z * 0.55 + (v.z < -1.4 ? sin(cola * 2.6 + v.z) * (v.z + 1.4) * 0.16 : 0.0);
	float c = cos(a), q = sin(a), x = v.x * (v.z > 0.0 ? respira : 1.0);
	v = vec3(x * c + v.z * q * 0.5, v.y, v.z - x * q);
	n = vec3(n.x * c + n.z * q, n.y, n.z * c - n.x * q);
}
void vertex() {
	reposo = VERTEX;
	clase = COLOR.r * 2.0;
	oscuro = COLOR.g;
	doblar(VERTEX, NORMAL, UV);
}
void fragment() {
	vec3 brillo;
	ALBEDO = color_piel(brillo);
	ROUGHNESS = 1.0;
	float borde = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	EMISSION = brillo + aura * (step(0.34, borde) * 0.75 + 0.05) + vec3(1.08, 1.0, 0.9) * destello;
}
#include "res://sombreadores/borde_luz.gdshaderinc"
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float k = pow(d, 0.6);
	DIFFUSE_LIGHT += mix(k, floor(k * 5.0 + 0.5) / 5.0, 0.85) * d / max(k, 0.001) * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += borde_luz(NORMAL, VIEW, LIGHT) * ATTENUATION * LIGHT_COLOR / PI;
}
