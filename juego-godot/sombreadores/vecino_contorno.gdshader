// Línea de tinta de los vecinos esculpidos. UV2.x la adelgaza en la cara y los dedos.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grosor = 0.005;
void vertex() {      // de lejos engorda lo justo para no perderse
	float lejos = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	VERTEX += NORMAL * UV2.x * clamp(lejos * 0.0013, grosor, 0.016);
}
void fragment() { ALBEDO = vec3(0.020, 0.010, 0.010); }
