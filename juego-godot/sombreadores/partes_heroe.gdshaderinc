// Lo que algunos trajes quitan del cuerpo del héroe. UV2.y dice qué es cada punto: 1, cabeza; 2 y 3, hombreras derecha e izquierda.
uniform bool capucha = false;       // con la capucha puesta no se ve la cabeza
uniform bool sin_hombrera = false;  // sin la izquierda
uniform bool dos_hombreras = false; // con la derecha también
varying float parte;
bool quitada(float p) {
	return (capucha && abs(p - 1.0) < 0.5) || (sin_hombrera && p > 2.5) || (!dos_hombreras && abs(p - 2.0) < 0.5);
}
