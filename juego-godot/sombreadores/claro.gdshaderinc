// Abre un claro alrededor del héroe en la roca que se pone entre él y la cámara, como el de los árboles.
// Lo que está a ras de sus pies no se toca: solo lo que levanta más que él un palmo.
global uniform vec3 pisa_heroe;
bool en_claro(vec3 punto, vec3 vista, mat4 a_vista) {
	if (punto.y < pisa_heroe.y + 0.6) return false;
	vec3 h = (a_vista * vec4(pisa_heroe + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
	if (vista.z < h.z + 0.4) return false;
	float lejos = length((vista.xy * (h.z / vista.z) - h.xy) * vec2(1.0, 0.85));
	vec2 q = floor((punto.xz + punto.y) * 16.0);
	return lejos < 1.35 || (lejos < 1.9 && mod(q.x + q.y, 2.0) < 0.5);
}
