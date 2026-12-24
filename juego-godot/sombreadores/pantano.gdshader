// Agua quieta del pantano: oscura, con lentejas de agua y un temblor muy lento. Donde cubre poco, apenas se aclara.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
global uniform float reloj_viento;
uniform sampler2D hondo : hint_depth_texture, filter_nearest;
uniform vec3 agua : source_color = vec3(0.075, 0.115, 0.105);
uniform vec3 poca : source_color = vec3(0.105, 0.128, 0.095);
uniform vec3 lenteja : source_color = vec3(0.23, 0.31, 0.11);
uniform float verde = 1.0;
varying vec3 mundo;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y);
}
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = floor(mundo.xz * 16.0) / 16.0;
	float z = texture(hondo, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float falta = VERTEX.z - v.z / v.w;
	vec2 va = vec2(reloj_viento * 0.05, reloj_viento * 0.02);
	float onda = nube(g * vec2(0.9, 2.6) + va * 3.0) * 0.6 + nube(g * vec2(2.1, 5.0) - va * 4.0) * 0.4;
	vec3 c = mix(agua, poca, smoothstep(1.1, 0.12, falta));
	c *= 0.85 + 0.35 * floor(onda * 5.0) / 5.0;
	if (onda > 0.71) c += vec3(0.05, 0.075, 0.08);
	float m = nube(g * 0.22 + 4.0) * 0.6 + nube(g * 0.75 + va) * 0.4;
	if (verde > 0.0 && m > 0.58 && azar(floor(mundo.xz * 9.0)) < (m - 0.55) * 7.0 * verde) c = lenteja * (0.75 + 0.5 * azar(floor(mundo.xz * 9.0) + 3.0));
	if (falta < 0.045 + 0.02 * sin(reloj_viento * 0.9 + g.x * 0.6)) c = mix(c, vec3(0.34, 0.38, 0.28), 0.55);
	ALBEDO = c;
	EMISSION = c * 0.25;
	ROUGHNESS = 1.0;
}
