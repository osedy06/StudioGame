// Agujero en el suelo que solo se ve con el farol: negro por dentro, con el borde azul que tiembla.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float fuerza = 0.0;
uniform float semilla = 0.0;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = floor((UV - 0.5) * 48.0) / 48.0;
	float a = atan(p.y, p.x);
	float r = length(p) * 2.6 + sin(a * 5.0 + semilla) * 0.09 + sin(a * 3.0 - TIME * 1.7 + semilla) * 0.05;
	if (r > 1.0 || azar(p * 97.0 + floor(TIME * 6.0) * 0.01) > fuerza * 1.2) discard;
	ALBEDO = r > 0.9 ? vec3(0.45, 0.8, 1.5) : r > 0.8 ? vec3(0.10, 0.16, 0.34) : vec3(0.006, 0.005, 0.014);
}
