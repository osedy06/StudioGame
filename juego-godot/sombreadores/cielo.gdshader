// Cielo con estrellas cuadradas. En el mundo, además, el horizonte pintado por Edu: día, atardecer y noche se funden.
shader_type sky;
uniform vec3 bajo = vec3(0.33, 0.13, 0.17);
uniform vec3 alto = vec3(0.028, 0.022, 0.075);
uniform float estrellas = 1.0;
uniform bool horizonte = false;
uniform sampler2D dia : source_color, filter_nearest, repeat_disable;
uniform sampler2D atardecer : source_color, filter_nearest, repeat_disable;
uniform sampler2D noche : source_color, filter_nearest, repeat_disable;
uniform vec3 peso = vec3(1.0, 0.0, 0.0);      // cuánto hay de día, de atardecer y de noche
uniform sampler2D alba : source_color, filter_nearest, repeat_disable;
uniform float es_alba = 0.0;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	float y = clamp(EYEDIR.y, -0.2, 1.0);
	float k = floor(smoothstep(-0.05, 0.55, y) * 9.0) / 9.0;
	vec3 c = mix(bajo, alto, k);
	if (horizonte) {
		// el dibujo mira al norte; a los lados se repite en espejo (2/PI: cierra sin junta al sur)
		float a = atan(EYEDIR.x, -EYEDIR.z) * 0.63662 + 0.5;
		vec2 u = vec2(1.0 - abs(mod(a, 2.0) - 1.0), clamp((440.0 - EYEDIR.y * 1000.0) / 580.0, 0.002, 0.998));
		COLOR = texture(dia, u).rgb * peso.x + mix(texture(atardecer, u).rgb, texture(alba, u).rgb, es_alba) * peso.y + texture(noche, u).rgb * peso.z;
		COLOR = mix(COLOR, bajo * 0.45, floor(smoothstep(0.06, 0.14, -EYEDIR.y) * 6.0) / 6.0); // más abajo del dibujo, bruma
	} else {
		vec2 u = vec2(atan(EYEDIR.x, EYEDIR.z) * 60.0, y * 90.0), i = floor(u);
		float e = azar(i);
		if (e > 0.985 && y > 0.12) c += vec3(0.7, 0.75, 1.0) * (0.35 + 0.65 * step(0.35, fract(e * 91.0 + TIME * 0.25))) * k * estrellas;
		COLOR = c;
	}
}
