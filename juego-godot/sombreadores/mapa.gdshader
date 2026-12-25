// El mapa del jugador: la miniatura de la zona a color, solo donde ya se ha estado. Lo de otra vida queda en sepia.
shader_type canvas_item;
uniform sampler2D celdas : filter_nearest, repeat_disable;   // qué casilla (r, g) se ve en cada punto; b distinto de 0 no vale
uniform sampler2D visto : filter_nearest, repeat_disable;    // por casilla: 0 nada, 1 otra vida, 2 esta vida
uniform float fuerza = 1.0;                                   // lo que se ve; menos de 1, lo que queda por encima al mirar bajo tierra
uniform vec2 metros;                                         // tamaño del papel
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
float mirar(vec2 m) {
	vec2 u = m / metros;
	if (u.x < 0.0 || u.y < 0.0 || u.x >= 1.0 || u.y >= 1.0) return 0.0;
	vec3 c = texelFetch(celdas, ivec2(u * vec2(textureSize(celdas, 0))), 0).rgb * 255.0 + 0.5;
	ivec2 i = ivec2(c.rg), t = textureSize(visto, 0);
	return i.x < t.x && i.y < t.y ? floor(texelFetch(visto, i, 0).r * 255.0 + 0.5) : 0.0;
}
void fragment() {
	vec2 m = UV * metros;
	vec2 g = floor(m * 6.0) / 6.0; // borde de tinta, irregular y en cuadritos
	g += (vec2(nube(g * 0.8), nube(g * 0.8 + 40.0)) - 0.5) * 3.4 + (vec2(nube(g * 2.7), nube(g * 2.7 + 40.0)) - 0.5) * 1.2;
	float v = mirar(g);
	float orla = min(min(mirar(g + vec2(0.45, 0.0)), mirar(g - vec2(0.45, 0.0))), min(mirar(g + vec2(0.0, 0.45)), mirar(g - vec2(0.0, 0.45))));
	vec3 c = texture(TEXTURE, UV).rgb;
	float gris = dot(c, vec3(0.3, 0.59, 0.11));
	if (v < 1.5) c = mix(vec3(0.42, 0.30, 0.19), vec3(0.90, 0.79, 0.58), smoothstep(0.0, 0.75, gris));
	if (orla < 0.5) c = mix(c, vec3(0.33, 0.20, 0.11), 0.75);
	COLOR = vec4(c, step(0.5, v) * fuerza);
}
