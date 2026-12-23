// Briznas de hierba: se mueven con el viento y se apartan al pasar el héroe o la criatura.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
global uniform float reloj_viento;
global uniform vec3 pisa_heroe;
global uniform vec3 pisa_criatura;
varying vec3 tono;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	float k = VERTEX.y * 2.2;
	w.x += k * 0.13 * sin(reloj_viento * 2.1 + base.x * 0.7 + base.z * 0.5) + k * 0.05 * sin(reloj_viento * 5.3 + base.x * 3.0);
	for (int i = 0; i < 2; i++) {
		vec3 q = i == 0 ? pisa_heroe : pisa_criatura;
		vec2 d = w.xz - q.xz;
		float f = max(0.0, 1.0 - length(d) / (i == 0 ? 1.0 : 2.6)) * step(abs(w.y - q.y), 1.4);
		w.xz += normalize(d + 0.001) * f * k * 0.5;
		w.y -= f * k * 0.16;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.25));
	tono = COLOR.rgb;
}
void fragment() {
	ALBEDO = tono;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
