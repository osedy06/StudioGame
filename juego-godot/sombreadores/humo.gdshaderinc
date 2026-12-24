// ¿Falta ya este cubito? Se deshace de abajo arriba, a trozos.
bool deshecho(vec3 q, float k) {
	if (k <= 0.0) return false;
	vec3 g = floor(q / 3.0);
	float a = fract(sin(dot(g, vec3(41.3, 289.1, 113.7))) * 43758.5), b = fract(sin(dot(q, vec3(12.9, 78.2, 37.7))) * 43758.5);
	return a * 0.55 + b * 0.25 + q.y * 0.0008 < k * 1.02;
}
