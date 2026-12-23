// Cielo del atardecer con estrellas cuadradas.
shader_type sky;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	float y = clamp(EYEDIR.y, -0.2, 1.0);
	float k = floor(smoothstep(-0.05, 0.55, y) * 9.0) / 9.0;
	vec3 c = mix(vec3(0.33, 0.13, 0.17), vec3(0.028, 0.022, 0.075), k);
	vec2 u = vec2(atan(EYEDIR.x, EYEDIR.z) * 60.0, y * 90.0), i = floor(u);
	float e = azar(i);
	if (e > 0.985 && y > 0.12) c += vec3(0.7, 0.75, 1.0) * (0.35 + 0.65 * step(0.35, fract(e * 91.0 + TIME * 0.25))) * k;
	COLOR = c;
}
