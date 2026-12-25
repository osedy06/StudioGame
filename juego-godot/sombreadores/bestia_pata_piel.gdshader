shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://sombreadores/piel_bestia.gdshaderinc"
// Una pata entera es un tubo que se dobla por cadera, rodilla y tobillo (los calcula bestia_pata.gd).
uniform vec3 cadera;
uniform vec3 rodilla = vec3(0.0, -1.0, 0.0);
uniform vec3 tobillo = vec3(0.0, -2.0, 0.0);
uniform vec3 polo = vec3(1.0, 0.0, 0.0);
uniform float grueso = 1.0;
uniform float talla = 1.18;
void doblar(inout vec3 v, inout vec3 n, vec2 uv) {
	float t = uv.y, T = t * 2.0, bend = 0.2;
	vec3 c;
	if (T < 1.0 - bend) c = mix(cadera, rodilla, T);
	else if (T > 1.0 + bend) c = mix(rodilla, tobillo, T - 1.0);
	else { float u = (T - 1.0 + bend) / (2.0 * bend); vec3 a = mix(cadera, rodilla, 1.0 - bend), b = mix(rodilla, tobillo, bend); c = a * (1.0 - u) * (1.0 - u) + rodilla * 2.0 * u * (1.0 - u) + b * u * u; }
	float w = clamp((T - 1.0 + bend) / (2.0 * bend), 0.0, 1.0);
	vec3 dir = normalize(mix(normalize(rodilla - cadera), normalize(tobillo - rodilla), w));
	vec3 sx = normalize(cross(dir, polo)), sy = normalize(cross(sx, dir));
	float R = talla * grueso * (T < 1.0 ? 0.25 - 0.1 * T + 0.055 * sin(T * 3.1) : 0.145 + 0.065 * sin((T - 1.0) * 3.1) * (1.6 - T * 0.5) - 0.055 * (T - 1.0)) + (abs(T - 1.0) < 0.12 ? 0.025 : 0.0);
	float q = uv.x * TAU;
	n = sx * sin(q) + sy * cos(q);
	v = c + n * R;
}
void vertex() {
	reposo = VERTEX; // la malla guarda la pata estirada, solo para colocar las manchas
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
