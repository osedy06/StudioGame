// Metal (o hueso) de las campanas, pintado a cuadros de 2,5 cm: reflejo por escalones, anillos, grabado y desgaste.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform vec3 hondo : source_color;
uniform vec3 sombra : source_color;
uniform vec3 medio : source_color;
uniform vec3 brillo : source_color;
uniform vec3 gasto : source_color;
uniform float cuanto_gasto = 0.4;
uniform bool grietas = false;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
void fragment() {
	vec2 c = floor(UV * 40.0);
	vec2 p = c / 40.0;
	// el reflejo: una franja clara arriba a la izquierda, otra más floja a la derecha y el borde en sombra
	vec3 n = normalize(NORMAL);
	float r = 0.42 + 0.30 * dot(n, normalize(vec3(-0.5, 0.6, 0.55))) + 0.34 * smoothstep(0.86, 0.98, dot(n, normalize(vec3(-0.45, 0.35, 0.8))))
		+ 0.16 * smoothstep(0.9, 1.0, dot(n, normalize(vec3(0.75, 0.1, 0.6)))) - 0.28 * smoothstep(0.55, 0.1, n.z);
	r += (azar(c) - 0.5) * 0.09 + (nube(p * 9.0) - 0.5) * 0.12;
	bool cuerpo = COLOR.g < 0.5 && COLOR.r < 0.5;
	if (cuerpo) {
		float y = -p.y;
		if (y > 0.2 && y < 0.24 || y > 0.69 && y < 0.735) r += 0.16;                    // anillos
		if (y > 0.25 && y < 0.28 || y > 0.745 && y < 0.775 || y > 0.17 && y < 0.2) r -= 0.2;
		if (y > 0.40 && y < 0.55) {                                                     // grabado: signos de 5 cuadros
			vec2 k = vec2(mod(c.x, 7.0), mod(-c.y, 40.0) - 16.0);
			float cual = floor(c.x / 7.0);
			if (k.x < 5.0 && k.y >= 0.0 && k.y < 6.0) {
				bool palo = k.x == 2.0 || (k.y == floor(azar(vec2(cual, 3.0)) * 5.0) && k.x > 0.0) || (azar(vec2(cual, 9.0)) > 0.5 && k.x == k.y - 1.0);
				if (palo) r -= 0.26;
			}
		}
		if (y > 0.98) r += 0.1;
	}
	vec3 col = r < 0.22 ? hondo : r < 0.44 ? sombra : r < 0.80 ? medio : brillo;
	if (r >= 0.30 && r < 0.44) col = mix(sombra, medio, 0.4);
	if (r >= 0.70 && r < 0.80) col = mix(medio, brillo, 0.35);
	float d = nube(p * vec2(6.0, 4.0) + 5.0) * 0.6 + nube(p * 17.0) * 0.4;
	if (cuerpo && d < cuanto_gasto && r < 0.74) col = mix(col, gasto, d < cuanto_gasto - 0.07 ? 0.7 : 0.4);
	if (grietas && cuerpo && abs(nube(p * vec2(5.0, 3.0) + 60.0) - 0.5) < 0.022) col = hondo;
	if (COLOR.r > 0.5) col = mix(hondo, sombra, 0.25);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = col * (r > 0.8 && COLOR.r < 0.5 ? 0.22 : 0.05);
}
