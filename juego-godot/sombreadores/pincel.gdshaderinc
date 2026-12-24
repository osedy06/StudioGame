// Lo que comparten los efectos de los ataques: ruido suave y bordes limpios de un solo pixel de pantalla.
float azar_p(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float nube_p(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar_p(i), azar_p(i + vec2(1, 0)), f.x), mix(azar_p(i + vec2(0, 1)), azar_p(i + 1.0), f.x), f.y);
}
float humo_p(vec2 p) { return nube_p(p) * 0.55 + nube_p(p * 2.1 + 7.3) * 0.3 + nube_p(p * 4.3 + 3.1) * 0.15; }
// 1 donde x pasa de cero, con el borde alisado.
float borde(float x) { return clamp(x / max(fwidth(x), 1e-4) + 0.5, 0.0, 1.0); }
