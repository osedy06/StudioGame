shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform float giro_camara;
uniform float frio = 0.0;   // 1: fuego fatuo, azul
varying float semilla;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + 1.0), f.x), f.y); }
void vertex() {
	semilla = MODEL_MATRIX[3].x * 3.0;
	// siempre de pie y mirando a la cámara, aunque el pilar se incline
	vec3 p = MODEL_MATRIX[3].xyz + vec3(cos(giro_camara), 0, -sin(giro_camara)) * VERTEX.x + vec3(0, VERTEX.y, 0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y), p = (floor(u * vec2(20.0, 28.0)) + 0.5) / vec2(20.0, 28.0);
	float q = floor(TIME * 14.0) / 14.0;
	float w = n(vec2(p.x * 4.0 + semilla, p.y * 3.0 - q * 3.4)) * 0.6 + n(vec2(p.x * 9.0 - semilla, p.y * 7.0 - q * 6.0)) * 0.4;
	float d = 1.0 - abs(p.x - 0.5) * 2.4 - p.y * 1.05 + w * 0.75 - 0.42;
	if (d < 0.08) discard;
	ALBEDO = d > 0.62 ? vec3(1.7, 1.45, 0.7) : d > 0.38 ? vec3(1.6, 0.6, 0.08) : d > 0.2 ? vec3(1.15, 0.2, 0.02) : vec3(0.4, 0.04, 0.03);
	ALBEDO = mix(ALBEDO, ALBEDO.bgr, frio);
}
