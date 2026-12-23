// Marca roja en el suelo: avisa de dónde va a caer un ataque.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float avance = 0.0;
uniform bool redondo = false;
uniform float largo = 10.0;
void fragment() {
	float k = 1.0;
	if (redondo) {
		vec2 q = (floor(UV * 40.0) + 0.5) / 40.0 - 0.5;
		float l = length(q) * 2.0, a = atan(q.y, q.x);
		bool e = l > 0.88 || abs(l - avance) < 0.06, s = l < avance && fract(a * 2.5 + l * 2.0) < 0.3;
		if (l > 1.0 || !(e || s)) discard;
		k = e ? 1.0 : 0.55;
	} else {
		vec2 q = vec2(floor(UV.x * largo * 9.0) / (largo * 9.0), floor(UV.y * 18.0) / 18.0);
		float e = abs(q.y - 0.5) * 2.0, ch = fract(q.x * largo * 0.8 + e * 0.45 - avance * 5.0);
		k = e > 0.86 ? 1.0 : step(0.62, ch) * 0.8;
		if (q.x > avance * 1.7 || k < 0.1) discard;
	}
	ALBEDO = vec3(1.25, 0.17, 0.05) * k;
}
