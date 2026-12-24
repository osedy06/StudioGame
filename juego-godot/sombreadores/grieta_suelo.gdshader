// Suelo flojo: casi no se ve, salvo con la luz del farol del espejo. Al ceder queda un agujero.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float ve = 0.0;       // cuánto la descubre el farol
uniform float roto = 0.0;     // 0, entera · 1, hundida
uniform float semilla = 0.0;
uniform float cruje = 0.0;
float azar(float n) { return fract(sin(n * 12.9898 + semilla * 3.17) * 43758.5453); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q), a = atan(q.y, q.x) / TAU + 0.5, raya = 0.0;
	for (int i = 0; i < 7; i++) {
		float n = float(i), tramo = floor(r * 6.0), entre = fract(r * 6.0);
		float hacia = (n + azar(n) * 0.7) / 7.0 + (mix(azar(n * 7.0 + tramo), azar(n * 7.0 + tramo + 1.0), entre) - 0.5) * 0.09;
		float d = abs(fract(a - hacia + 0.5) - 0.5) * TAU * r;
		if (r < 0.45 + 0.5 * azar(n + 20.0)) raya = max(raya, smoothstep(0.006, -0.006, d - 0.030 * (1.25 - r)));
	}
	float g = a * 13.0, aro = 0.62 + 0.13 * mix(azar(floor(g) + 40.0), azar(mod(floor(g) + 1.0, 13.0) + 40.0), fract(g)); // borde roto, de lado en lado
	bool hoyo = r < aro * roto;
	if (hoyo) {
		float fondo = smoothstep(aro - 0.2, aro, r + 0.10 * step(q.y, 0.0));
		ALBEDO = mix(vec3(0.004, 0.004, 0.010), vec3(0.07, 0.065, 0.085), fondo);
	} else {
		float nivel = mix(ve * (0.75 + 0.25 * sin(TIME * 2.4 + r * 6.0)), 0.5, roto);
		if (raya < 0.5 || nivel < 0.03 || r > 0.97) discard;
		ALBEDO = mix(vec3(0.05, 0.05, 0.07), vec3(0.42, 0.88, 1.0) * 0.95, nivel * (1.0 - roto)) + vec3(0.5) * cruje;
		ALPHA = clamp(0.16 + nivel * 1.3 + cruje, 0.0, 1.0) * raya;
	}
}
