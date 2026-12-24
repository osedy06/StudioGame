// Barro hondo. Con "burbujas" respira: círculos que se hinchan y revientan. Sin ellas está liso, demasiado liso.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
global uniform float reloj_viento;
uniform float burbujas = 1.0;
uniform bool redondo = false;
varying vec3 mundo;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = floor(mundo.xz * 16.0) / 16.0;
	vec2 e = abs(UV * 2.0 - 1.0);
	float borde = redondo ? length(e) : max(e.x, e.y);
	if (borde + (nube(g * 1.7) - 0.5) * 0.28 > 0.93) discard;
	float n = nube(g * vec2(0.8, 1.9) + reloj_viento * 0.02) * 0.65 + nube(g * 2.7) * 0.35;
	vec3 c = mix(vec3(0.075, 0.055, 0.042), vec3(0.21, 0.155, 0.105), floor(n * 6.0) / 6.0);
	if (n > 0.66) c += vec3(0.045, 0.045, 0.04);
	vec2 q = floor(g * 0.8), f = fract(g * 0.8) - 0.5;
	float t = fract(reloj_viento * 0.28 + azar(q) * 7.0);
	float r = length(f - (vec2(azar(q + 5.0), azar(q + 9.0)) - 0.5) * 0.5);
	float R = 0.20 * t;
	if (burbujas > 0.5 && azar(q + 2.0) < 0.6) {
		if (t < 0.8 && r < R) c = mix(vec3(0.25, 0.19, 0.13), vec3(0.42, 0.35, 0.25), step(0.4, 1.0 - r / R));
		else if (t >= 0.8 && abs(r - R * 1.25) < 0.03) c = vec3(0.05, 0.035, 0.03);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
