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
	// lenguas que suben, con el borde limpio y tres tonos que se funden
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float q = TIME;
	p.x += (n(vec2(p.y * 3.0 - q * 2.2, semilla)) - 0.5) * 0.22 * p.y;
	float w = n(vec2(p.x * 4.0 + semilla, p.y * 3.0 - q * 3.4)) * 0.55 + n(vec2(p.x * 9.0 - semilla, p.y * 7.0 - q * 6.0)) * 0.30 + n(vec2(p.x * 19.0 + semilla, p.y * 13.0 - q * 9.0)) * 0.15;
	float d = 1.0 - abs(p.x - 0.5) * 2.4 - p.y * 1.05 + w * 0.75 - 0.42;
	d = min(d, p.y * 6.0 + 0.45 - abs(p.x - 0.5) * 2.6);                 // la base se redondea
	float forma = clamp((d - 0.08) / max(fwidth(d), 1e-4) + 0.5, 0.0, 1.0);
	if (forma < 0.01) discard;
	vec3 c = mix(vec3(0.55, 0.05, 0.03), vec3(1.15, 0.2, 0.02), smoothstep(0.10, 0.22, d));
	c = mix(c, vec3(1.6, 0.6, 0.08), smoothstep(0.30, 0.42, d));
	c = mix(c, vec3(1.7, 1.45, 0.7), smoothstep(0.52, 0.70, d));
	ALBEDO = mix(c, c.bgr, frio);
	ALPHA = forma;
}
