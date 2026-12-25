// Tela de la capa: hilos y pliegues en cuadraditos del mismo tamaño que los del héroe.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform float golpe = 0.0;
uniform vec3 color_tela : source_color = vec3(0.0); // en negro, la roja de siempre
uniform vec3 color_forro : source_color = vec3(0.0); // por dentro; en negro, la misma tela a oscuras
uniform float jirones = 0.0;   // cuánto le falta por abajo, a tiras
varying vec2 tela;
void vertex() { tela = UV; }
void fragment() {
	vec2 q = floor(tela * vec2(26.0, 40.0)) / vec2(26.0, 40.0);
	if (jirones > 0.0) {
		float tira = abs(fract(tela.x * 6.0 + 0.2) - 0.5) * 2.0;
		float largo = 0.55 + 0.45 * fract(sin(floor(tela.x * 6.0 + 0.2) * 91.7) * 437.5);
		if (q.y > 1.0 - jirones * tira * largo) { discard; }
	}
	float pliegue = sin(q.x * 19.0 + sin(q.y * 5.0) * 0.8) * 0.5 + 0.5;
	float r = fract(sin(dot(q, vec2(12.9, 78.2))) * 43758.5);
	float n = pliegue * 2.4 + r * 0.8 - q.y * 0.5;
	vec3 c = n < 0.6 ? vec3(0.13, 0.008, 0.016) : n < 1.5 ? vec3(0.24, 0.012, 0.024) : n < 2.4 ? vec3(0.41, 0.02, 0.034) : vec3(0.58, 0.045, 0.05);
	if (color_tela.r + color_tela.g + color_tela.b > 0.001) { c = color_tela * (c.r / 0.41); }
	if (q.y > 0.95) { c *= 0.45; }
	if (FRONT_FACING && color_forro.r + color_forro.b > 0.001) { c = color_forro * (c.r / max(color_tela.r, 0.001)); } // la cara de dentro es esta
	if (!FRONT_FACING) { c *= 0.45; NORMAL = -NORMAL; }
	ALBEDO = mix(c, vec3(1.0, 0.12, 0.06), clamp(golpe, 0.0, 0.8));
	EMISSION = ALBEDO * 0.1;
	ROUGHNESS = 1.0;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float k = pow(d, 0.6);
	DIFFUSE_LIGHT += mix(k, floor(k * 5.0 + 0.5) / 5.0, 0.85) * d / max(k, 0.001) * LIGHT_COLOR / PI;
}
