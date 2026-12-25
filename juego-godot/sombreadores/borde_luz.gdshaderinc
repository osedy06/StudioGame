// Luz de borde (fresnel): el filo de una figura se enciende por el lado que mira a la luz. A oscuras no brilla nada.
float borde_luz(vec3 n, vec3 v, vec3 l) {
	return pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0) * smoothstep(-0.1, 0.5, dot(n, l)) * 1.3;
}
