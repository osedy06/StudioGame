// Lectura de pixel art siempre nítida: cada pixel del dibujo conserva un borde duro de un solo pixel
// de pantalla. Ni borroso de cerca ni con parpadeos de lejos.
vec2 uv_nitida(vec2 uv, vec2 tam) {
	vec2 p = uv * tam;
	vec2 ancho = max(fwidth(p), vec2(1e-4));
	vec2 junta = floor(p + 0.5);
	return (junta + clamp((p - junta) / ancho, -0.5, 0.5)) / tam;
}
#define leer_nitido(dibujo_, uv_) textureGrad(dibujo_, uv_nitida(uv_, vec2(textureSize(dibujo_, 0))), dFdx(uv_), dFdy(uv_))
