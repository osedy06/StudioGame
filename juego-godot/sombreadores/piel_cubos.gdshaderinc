// El color de los modelos 3D: cubitos del tamaño de los pixeles del dibujo. Con HUMO definido, se puede desvanecer.
uniform sampler3D color_cubos : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 origen;   // en pixeles
uniform float pixel = 0.02;
uniform float golpe = 0.0;
uniform vec3 aura = vec3(0.0);
uniform float ardor = 0.0; // la furia: la piel se enciende por dentro, más en las grietas
varying vec3 reposo;
#ifdef CARA
// La cara dibujada, puesta de frente sobre la cabeza. "cara_sitio": altura de la nuca, tamaño de la cabeza y 1 si la hay.
uniform sampler2D cara : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 cara_sitio = vec3(0.0);
vec3 con_cara(vec3 c, vec3 r) {
	vec2 h = vec2(r.x, r.y - cara_sitio.x) / cara_sitio.y;       // medida como la cabeza del héroe, desde el cuello
	vec2 uv = vec2(h.x / 0.216 + 0.5, (0.218 - h.y) / 0.232);
	vec4 d = texture(cara, uv);
	return mix(c, d.rgb, d.a * step(0.03 * cara_sitio.y, r.z) * step(abs(uv.x - 0.5), 0.5) * step(abs(uv.y - 0.5), 0.5));
}
#endif
#ifdef ROPA
uniform vec3 color_tela : source_color = vec3(0.0);    // el lino de la ropa; en negro, se queda como está
uniform bool capucha = false;
uniform bool sin_hombrera = false;
uniform vec3 color_ribete : source_color = vec3(0.0);  // lo rojo: faja, cuello y costuras
uniform sampler3D zonas : filter_linear_mipmap, repeat_disable; // dónde hay piel (rojo), pantalón (verde) y botas (azul)
uniform vec3 color_piel : source_color = vec3(0.0);    // estos tres, en negro, dejan el color dibujado
uniform vec3 color_pantalon : source_color = vec3(0.0);
uniform vec3 color_botas : source_color = vec3(0.0);
const vec3 PIEL_DIBUJADA = vec3(0.838, 0.468, 0.262);  // el tono medio del dibujo: lo más claro y lo más oscuro se guardan
vec3 tenir_zonas(vec3 c, vec3 z) {
	float alto = max(c.r, max(c.g, c.b));
	c = mix(c, min(color_piel * c / PIEL_DIBUJADA, vec3(1.0)), z.r * step(0.001, dot(color_piel, vec3(1.0))));
	c = mix(c, color_pantalon * clamp(alto / 0.042, 0.35, 1.5), z.g * step(0.001, dot(color_pantalon, vec3(1.0))));
	return mix(c, color_botas * clamp(alto / 0.083, 0.3, 1.5), z.b * step(0.001, dot(color_botas, vec3(1.0))));
}
vec3 tenir(vec3 c, vec3 r) {
	if (color_tela.r + color_tela.g + color_tela.b < 0.001 || r.y > 1.56 || r.y < 0.55 || abs(r.x) > 0.36) return c;
	float alto = max(c.r, max(c.g, c.b));
	float sat = (alto - min(c.r, min(c.g, c.b))) / max(alto, 0.001);
	if (c.r > c.g * 4.0) return color_ribete.r + color_ribete.g + color_ribete.b < 0.001 ? c : color_ribete * clamp(c.r / 0.42, 0.3, 1.25);
	if (alto > 0.12 && c.r > c.b * 1.2 && sat < 0.62 && c.g > c.r * 0.6) return color_tela * clamp(c.g / 0.55, 0.25, 1.3);
	return c;
}
#endif
#ifdef HUMO
uniform float humo = 0.0;   // 0, entera · 1, desvanecida: se va deshaciendo en cubitos
#include "humo.gdshaderinc"
#endif
#ifdef GRIETAS
uniform float grietas = 1.0;   // cuánto alumbran las grietas; 0, apagadas
uniform vec3 luz_grietas : source_color = vec3(0.55, 0.9, 1.0);
varying float brillo_metal;
#endif
void vertex() { reposo = CUSTOM0.xyz; }
void fragment() {
#ifdef ROPA
	// con la capucha puesta no se ve la cabeza; con otras hombreras, no se ve la suya
	if (capucha && (reposo.y > 1.50 || (reposo.z < -0.135 && reposo.y > 1.15) || (reposo.y > 1.42 && abs(reposo.x) < 0.2 && length(reposo.xz) > 0.115))) discard;
	if (sin_hombrera && reposo.x > 0.15 && reposo.x < 0.44 && reposo.y > 1.34 && abs(length(reposo.yz - vec2(1.42, 0.0)) - 0.093) < 0.031) discard;
#endif
#ifdef HUMO
	if (deshecho(floor(reposo / pixel), humo)) discard;
#endif
	vec3 p = reposo / pixel - origen;
	vec3 ancho = max(fwidth(p), vec3(1e-4));
	vec3 junta = floor(p + 0.5);
	vec3 q = junta + clamp((p - junta) / ancho, -0.5, 0.5);
	vec3 c = textureGrad(color_cubos, q / vec3(textureSize(color_cubos, 0)), dFdx(p) / vec3(textureSize(color_cubos, 0)) * 0.6, dFdy(p) / vec3(textureSize(color_cubos, 0)) * 0.6).rgb;
#ifdef CARA
	if (cara_sitio.z > 0.5) c = con_cara(c, reposo);
#endif
#ifdef ROPA
	vec3 zona = textureGrad(zonas, q / vec3(textureSize(color_cubos, 0)), dFdx(p) / vec3(textureSize(color_cubos, 0)) * 0.6, dFdy(p) / vec3(textureSize(color_cubos, 0)) * 0.6).rgb;
	c = max(zona.r, max(zona.g, zona.b)) > 0.5 ? tenir_zonas(c, zona) : tenir(c, reposo);
	if (sin_hombrera && reposo.x > 0.3 && reposo.x < 0.44 && c.r > c.g * 4.0) c = vec3(0.02, 0.02, 0.026); // lo que queda de su lámina roja es manga
#endif
	ALBEDO = mix(c, vec3(1.0, 0.12, 0.06), clamp(golpe, 0.0, 0.8));
	ROUGHNESS = 1.0;
	float borde = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
#ifdef GRIETAS
	float g = smoothstep(0.970, 0.995, c.b);
	ALBEDO = mix(ALBEDO, ALBEDO * (0.35 + 0.65 * grietas), g);
#ifdef MATE
	ALBEDO = mix(ALBEDO, luz_grietas * grietas, g); // aquí la luz pone también el color (los ojos del Ladrón)
	brillo_metal = 0.0;
#else
	brillo_metal = 1.0 - g;
#endif
#endif
	float claro_piel = dot(ALBEDO, vec3(0.33));
	ALBEDO *= mix(vec3(1.0), vec3(0.72, 0.42, 0.40), ardor);
	EMISSION = ALBEDO * 0.10 + vec3(0.95, 0.16, 0.03) * ardor * (1.0 - smoothstep(0.03, 0.2, claro_piel)) + aura * step(0.3, borde) + vec3(0.8, 0.1, 0.05) * clamp(golpe, 0.0, 1.0);
#ifdef GRIETAS
	EMISSION += luz_grietas * g * grietas * 0.9;
#endif
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float k = pow(d, 0.6);
#ifdef GRIETAS
	float r = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 26.0) * ATTENUATION;
	DIFFUSE_LIGHT += floor(r * 3.0 + 0.5) / 3.0 * 0.5 * brillo_metal * LIGHT_COLOR / PI;
#endif
	DIFFUSE_LIGHT += mix(k, floor(k * 5.0 + 0.5) / 5.0, 0.85) * d / max(k, 0.001) * LIGHT_COLOR / PI;
}
