// Suelo de las zonas grandes. "plano" guarda un tipo por metro: 0 hierba, 1 tierra, 2 empedrado, 3 roca, 4 losa, 5 hierba de bosque, 6 roca maciza a oscuras.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
#include "res://sombreadores/claro.gdshaderinc"
uniform sampler2D plano : filter_nearest, repeat_disable;
uniform vec2 plano_origen;
uniform sampler2D empedrado : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D empedrado_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hierba : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hierba_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tierra_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hojarasca : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hojarasca_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roca : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roca_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D losa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D losa_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool cueva = false;
uniform float deshace = 0.0;
varying vec3 mundo;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
int tipo_en(ivec2 c) {
	return int(texelFetch(plano, clamp(c, ivec2(0), textureSize(plano, 0) - 1), 0).r * 255.0 + 0.5);
}
// El tipo que más pesa entre los cuatro vecinos, con el borde movido por ruido: sale irregular, como pintado a mano.
int tipo_suave(vec2 q) {
	vec2 g = floor(q * 16.0) / 16.0;
	vec2 m = vec2(nube(g * 0.9), nube(g * 0.9 + 31.0)) - 0.5 + (vec2(nube(g * 3.1 + 7.0), nube(g * 3.1 + 51.0)) - 0.5) * 0.45;
	vec2 p = g - plano_origen - 0.5 + m * 0.9;
	ivec2 c = ivec2(floor(p));
	vec2 f = fract(p);
	int a = tipo_en(c), b = tipo_en(c + ivec2(1, 0)), d = tipo_en(c + ivec2(0, 1)), e = tipo_en(c + ivec2(1, 1));
	if (a == b && a == d && a == e) return a;
	if (tipo_en(ivec2(floor(q - plano_origen))) == 6 || a == 6 || b == 6 || d == 6 || e == 6) { // la roca maciza acaba justo donde acaba su pared
		p = q - plano_origen - 0.5;
		c = ivec2(floor(p));
		f = fract(p);
		a = tipo_en(c); b = tipo_en(c + ivec2(1, 0)); d = tipo_en(c + ivec2(0, 1)); e = tipo_en(c + ivec2(1, 1));
		if (a == b && a == d && a == e) return a;
	}
	float pa = (1.0 - f.x) * (1.0 - f.y), pb = f.x * (1.0 - f.y), pd = (1.0 - f.x) * f.y, pe = f.x * f.y;
	float va = pa + (b == a ? pb : 0.0) + (d == a ? pd : 0.0) + (e == a ? pe : 0.0);
	float vb = pb + (a == b ? pa : 0.0) + (d == b ? pd : 0.0) + (e == b ? pe : 0.0);
	float vd = pd + (a == d ? pa : 0.0) + (b == d ? pb : 0.0) + (e == d ? pe : 0.0);
	float ve = pe + (a == e ? pa : 0.0) + (b == e ? pb : 0.0) + (d == e ? pd : 0.0);
	float mejor = max(max(va, vb), max(vd, ve));
	return va == mejor ? a : vb == mejor ? b : vd == mejor ? d : e;
}
bool verde(int t) { return t == 0 || t == 5; }
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (!IN_SHADOW_PASS && en_claro(mundo, VERTEX, VIEW_MATRIX)) discard;
	if (deshace > 0.0 && azar(floor(mundo.xz * 12.0) + 3.0) < deshace) discard;
	vec2 q = mundo.xz;
	int t = tipo_suave(q);
	float sombra = 1.0;
	if (verde(t)) { // la hierba acaba en un borde de tierra, y antes de él se oscurece
		int c = tipo_suave(q + vec2(0.16, 0.0)), d = tipo_suave(q - vec2(0.16, 0.0)), e = tipo_suave(q + vec2(0.0, 0.2)), f = tipo_suave(q - vec2(0.0, 0.2));
		if (c == 2 || d == 2 || e == 2 || f == 2) t = 1;
		else if (!verde(c) || !verde(d) || !verde(e) || !verde(f)) sombra = 0.55;
	}
	vec2 ue = q / 2.75, uh = q / 5.12, ut = q / 5.12 + 0.37, ur = q / 5.12, ul = q / vec2(2.818, 0.4545);
	vec3 col, nor = vec3(0.5, 0.5, 1.0);
	if (t == 2) { col = leer_nitido(empedrado, ue).rgb; nor = texture(empedrado_relieve, ue).rgb; }
	else if (t == 1) { col = leer_nitido(tierra, ut).rgb; nor = texture(tierra_relieve, ut).rgb; }
	else if (t == 3) { col = leer_nitido(roca, ur).rgb; nor = texture(roca_relieve, ur).rgb; }
	else if (t == 6) { col = leer_nitido(roca, ur).rgb * vec3(0.16, 0.15, 0.2); nor = texture(roca_relieve, ur).rgb; }
	else if (t == 4) { col = leer_nitido(losa, ul).rgb; nor = texture(losa_relieve, ul).rgb; }
	else { // el dibujo se gira y se corre a manchas, para que no se note que se repite
		float giro = floor(nube(floor(q * 16.0) / 16.0 * 0.45 + 17.0) * 7.0);
		if (mod(giro, 2.0) > 0.5) uh = uh.yx;
		uh += vec2(giro * 0.37, giro * 0.61);
		vec2 p = floor(q * 16.0) / 16.0;
		if (t == 5 && nube(p * 0.31 + 3.0) * 0.65 + nube(p * 1.7) * 0.35 > 0.42) { // bajo los árboles se junta la hojarasca
			col = leer_nitido(hojarasca, uh).rgb * sombra; nor = texture(hojarasca_relieve, uh).rgb;
		} else { col = leer_nitido(hierba, uh).rgb * sombra; nor = texture(hierba_relieve, uh).rgb; if (t == 5) col *= vec3(0.62, 0.80, 0.72); }
	}
	vec2 g = floor(q * 16.0) / 16.0;
	if (cueva && t == 3) { // la roca viva asoma entre tierra pisada, con charcos y guijarros
		float a = nube(g * 0.33 + 5.0) * 0.6 + nube(g * 1.3 + 2.0) * 0.28 + nube(g * 4.0) * 0.12;
		if (a > 0.47) {
			col = leer_nitido(tierra, ut).rgb * vec3(0.56, 0.52, 0.62); nor = texture(tierra_relieve, ut).rgb;
			if (a < 0.485) col *= 0.6;
			float canto = azar(floor(q * 5.0) + 11.0);
			vec2 e = fract(q * 5.0) - 0.5 - (vec2(azar(floor(q * 5.0)), azar(floor(q * 5.0) + 7.0)) - 0.5) * 0.5;
			e = floor(e * 3.2 * 5.0) / 16.0;
			if (canto > 0.93 && length(e * vec2(1.0, 1.4)) < 0.24) col = vec3(0.15, 0.13, 0.17) * (e.y < 0.0 ? 1.35 : 0.6);
		}
		float w = nube(g * 0.27 + 60.0) * 0.72 + nube(g * 1.5 + 13.0) * 0.28;
		if (w > 0.735) { // charco: oscuro, con el borde claro y un brillo que se mueve despacio
			col = mix(vec3(0.035, 0.06, 0.12), col * 0.35, 0.3);
			nor = vec3(0.5, 0.5, 1.0);
			float b = nube(g * vec2(1.6, 4.5) + vec2(floor(TIME * 3.0) * 0.06, 0.0));
			if (b > 0.74) col += vec3(0.10, 0.17, 0.26);
		} else if (w > 0.722) col *= 0.45;
	}
	float m = floor((nube(g * 0.35) * 0.6 + nube(g * 0.9 + 9.0) * 0.4) * 6.0) / 6.0;
	ALBEDO = col * mix(vec3(0.74, 0.70, 0.84), vec3(1.12, 1.06, 0.96), m);
	NORMAL_MAP = nor;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = 1.0;
}
