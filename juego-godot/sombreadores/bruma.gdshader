// Bruma con volumen pegada al suelo: bancos de ruido que se mueven despacio y dejan ver los rayos de luz.
shader_type fog;
#include "res://sombreadores/ruido.gdshaderinc"
uniform float suelo = 0.0;
uniform float densidad = 0.02;
uniform float alto = 2.5;
uniform vec3 color : source_color = vec3(0.8);
void fog() {
	vec2 q = WORLD_POSITION.xz, va = vec2(TIME * 0.05, TIME * 0.02);
	float n = nube(q * 0.13 + va) * 0.65 + nube(q * 0.42 - va * 1.7 + WORLD_POSITION.y * 0.4) * 0.35;
	DENSITY = densidad * (0.25 + 1.5 * smoothstep(0.35, 0.8, n)) * exp(-max(0.0, WORLD_POSITION.y - suelo) / alto);
	ALBEDO = color;
}
