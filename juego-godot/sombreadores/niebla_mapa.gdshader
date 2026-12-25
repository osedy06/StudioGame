// La niebla del mapamundi: tapa el pergamino salvo alrededor de los territorios ya pisados, y se mueve despacio.
shader_type canvas_item;
uniform vec2 metros;            // tamaño del pergamino
uniform vec4 claros[8];         // rectángulos despejados, en metros de papel: x, y, ancho, alto
uniform int cuantos = 0;
uniform float quieta = 0.0;     // tiempo; lo lleva el mapa, porque el juego está en pausa
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
float vapor(vec2 p) { return nube(p) * 0.5 + nube(p * 2.1 + 7.0) * 0.28 + nube(p * 4.3 + 3.0) * 0.22; }
void fragment() {
	vec2 m = floor(UV * metros * 1.5) / 1.5; // en cuadritos, como el resto del dibujo
	float lejos = 1000.0;
	for (int i = 0; i < cuantos; i++) {
		vec2 c = claros[i].xy + claros[i].zw * 0.5;
		vec2 d = abs(m - c) - claros[i].zw * 0.5 + 12.0;
		lejos = min(lejos, length(max(d, 0.0)) + min(max(d.x, d.y), 0.0));
	}
	float v = vapor(m * 0.022 + vec2(quieta * 0.03, quieta * 0.011));
	float w = vapor(m * 0.05 - vec2(quieta * 0.02, 0.0) + 31.0);
	float tapa = smoothstep(8.0, 46.0, lejos + (v - 0.5) * 62.0);
	vec3 c = mix(vec3(0.60, 0.57, 0.52), vec3(0.95, 0.92, 0.84), floor((v * 0.6 + w * 0.4) * 9.0) / 7.0);
	COLOR = vec4(c, tapa * clamp(0.42 + floor(w * 10.0) / 10.0 * 0.85, 0.0, 0.98));
}
