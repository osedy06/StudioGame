// Objetos con volumen (puestos, faroles, columnas...). El color va en los vértices y aquí se le pone la veta, a píxeles.
// COLOR.a dice de qué es: 0 tela, 1 piedra, 2 madera, 3 metal, 4 cristal que alumbra, 5 llama (en quintos).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
instance uniform float fuerza_luz = 0.0;
instance uniform float golpe = 0.0;
varying vec4 canto;                      // metros hasta cada borde de la cara

const float PIXELES = 40.0;              // por metro, como el resto del dibujo

float azar(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.85); }
float mancha(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	canto = CUSTOM0;
	if (COLOR.a > 0.9) {
		VERTEX.x += sin(TIME * 9.0 + UV.y * 14.0 + MODEL_MATRIX[3].x) * UV.y * 0.09;
		VERTEX.y *= 1.0 + sin(TIME * 13.0 + MODEL_MATRIX[3].z) * 0.05;
	}
}

void fragment() {
	int tipo = int(COLOR.a * 5.0 + 0.5);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec2 q = floor(UV * PIXELES);
	float cerca = clamp(1.6 - fwidth(UV.x) * PIXELES * 0.6 - fwidth(UV.y) * PIXELES * 0.6, 0.0, 1.0);
	float tono = 0.0;
	if (tipo == 2) {
		tono = (azar(vec2(floor(q.x / 9.0 + azar(vec2(q.y, 3.0)) * 7.0), q.y)) - 0.5) * 0.42;
	} else if (tipo == 1) {
		tono = (mancha(q / 5.0) - 0.5) * 0.5 + (azar(q) - 0.5) * 0.16;
		float musgo = step(0.66, mancha(q / 7.0 + 31.0)) * step(0.35, azar(q + 7.0));
		c = mix(c, vec3(0.13, 0.17, 0.05), musgo * 0.55 * cerca);
	} else if (tipo < 4) {
		tono = (azar(floor(q / 2.0)) - 0.5) * 0.14;
	}
	if (tipo < 4) {
		float d = min(min(canto.x, canto.y), min(canto.z, canto.w));
		tono += d < 0.022 ? -0.34 : (d < 0.05 ? 0.14 : 0.0);
	}
	ALBEDO = c * (1.0 + tono * cerca);
	ROUGHNESS = clamp((tipo == 3 ? 0.35 : tipo == 1 ? 0.65 : tipo == 2 ? 0.75 : 1.0) - tono * 0.5, 0.2, 1.0);
	EMISSION = vec3(1.0, 0.25, 0.15) * golpe;
	if (tipo == 4) EMISSION += c * (0.15 + fuerza_luz);
	if (tipo == 5) EMISSION += c * 1.5;
}
