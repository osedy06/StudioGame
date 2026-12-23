shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grosor = 0.026;
// El lomo se dobla al girar y la cola se mueve sola.
uniform float curva = 0.0;
uniform float respira = 1.0;
uniform float cola = 0.0;
void doblar(inout vec3 v, inout vec3 n, vec2 uv) {
	float a = curva * v.z * 0.55 + (v.z < -1.4 ? sin(cola * 2.6 + v.z) * (v.z + 1.4) * 0.16 : 0.0);
	float c = cos(a), q = sin(a), x = v.x * (v.z > 0.0 ? respira : 1.0);
	v = vec3(x * c + v.z * q * 0.5, v.y, v.z - x * q);
	n = vec3(n.x * c + n.z * q, n.y, n.z * c - n.x * q);
}
void vertex() {
	doblar(VERTEX, NORMAL, UV);
	VERTEX += NORMAL * grosor;
}
void fragment() { ALBEDO = vec3(0.011, 0.005, 0.012); }
