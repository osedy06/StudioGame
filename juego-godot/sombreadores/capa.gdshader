// Tela de la capa: pliegues pintados en manchas lisas, como la ropa de las láminas.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform float golpe = 0.0;
uniform vec3 color_tela : source_color = vec3(0.0); // en negro, la roja de siempre
uniform vec3 color_forro : source_color = vec3(0.0); // por dentro; en negro, la misma tela a oscuras
uniform float jirones = 0.0;   // cuánto le falta por abajo, a tiras
varying vec2 tela;
void vertex() { tela = UV; }
void fragment() {
	if (jirones > 0.0) {
		float tira = abs(fract(tela.x * 6.0 + 0.2) - 0.5) * 2.0;
		float largo = 0.55 + 0.45 * fract(sin(floor(tela.x * 6.0 + 0.2) * 91.7) * 437.5);
		if (tela.y > 1.0 - jirones * tira * largo) { discard; }
	}
	float onda = tela.x * 19.0 + sin(tela.y * 5.0) * 0.8;
	float n = (sin(onda) * 0.5 + 0.5) * (0.75 + 0.25 * sin(tela.y * 7.0 + tela.x * 11.0)) * 2.6 - tela.y * 0.4 + 0.3;
	float borra = max(fwidth(n), 0.05);
	vec3 c = mix(vec3(0.20, 0.011, 0.021), vec3(0.34, 0.018, 0.030), smoothstep(0.7 - borra, 0.7 + borra, n));
	c = mix(c, vec3(0.43, 0.026, 0.037), smoothstep(1.9 - borra, 1.9 + borra, n));
	c *= mix(1.0, 0.35, smoothstep(0.90, 1.0, 1.0 - abs(fract(onda / TAU) * 2.0 - 1.0)) * smoothstep(0.15, 0.6, tela.y) * 0.7); // la raya de tinta del pliegue
	if (color_tela.r + color_tela.g + color_tela.b > 0.001) { c = color_tela * (c.r / 0.41); }
	c *= mix(1.0, 0.12, step(0.982, max(tela.y, abs(tela.x - 0.5) * 2.0)));
	if (FRONT_FACING && color_forro.r + color_forro.b > 0.001) { c = color_forro * (c.r / max(color_tela.r, 0.001)); } // la cara de dentro es esta
	if (!FRONT_FACING) { c *= 0.45; NORMAL = -NORMAL; }
	ALBEDO = mix(c, vec3(1.0, 0.12, 0.06), clamp(golpe, 0.0, 0.8));
	EMISSION = ALBEDO * 0.1;
	ROUGHNESS = 1.0;
}
#include "luz_tinta.gdshaderinc"
