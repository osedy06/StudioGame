// Reflejo plano: la escena vista del revés desde debajo del agua (agua_espejo.gd). La imagen sale volteada de lado.
uniform sampler2D espejo : source_color, filter_linear, repeat_disable, hint_default_black;
uniform float refleja = 0.0;             // 0, apagado
vec4 reflejo_plano(vec2 sitio, vec2 ondas, float de_frente) { // rgb, color; a, cuánto se ve
	float k = refleja * (0.45 + 0.55 * pow(1.0 - clamp(de_frente, 0.0, 1.0), 2.0)); // rasante refleja más
	return vec4(texture(espejo, vec2(1.0 - sitio.x, sitio.y) + ondas).rgb, k);
}
