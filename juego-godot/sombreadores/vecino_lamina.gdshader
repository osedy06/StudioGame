// Vecinos esculpidos sobre su lámina: cada punto mira a la vista de frente, de espalda o de lado, según hacia dónde da.
// CUSTOM0: sitio en la textura de frente (xy) y de espalda (zw). CUSTOM1: sitio de lado (xy), cuánto es lado (z) y cuánto espalda (w).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D lamina : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float golpe = 0.0;
uniform vec3 aura = vec3(0.0);
uniform float propia = 0.10;     // la luz que ya trae pintada
varying vec4 sitio_a;
varying vec4 sitio_b;
void vertex() { sitio_a = CUSTOM0; sitio_b = CUSTOM1; }
void fragment() {
	vec3 frente = texture(lamina, sitio_a.xy).rgb;
	vec3 atras = texture(lamina, sitio_a.zw).rgb;
	vec3 lado = texture(lamina, sitio_b.xy).rgb;
	vec3 c = mix(mix(frente, atras, sitio_b.w), lado, sitio_b.z);
	ALBEDO = mix(c, vec3(1.0, 0.12, 0.06), clamp(golpe, 0.0, 0.8));
	ROUGHNESS = 1.0;
	float borde = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	EMISSION = ALBEDO * propia + aura * step(0.3, borde) + vec3(0.8, 0.1, 0.05) * clamp(golpe, 0.0, 1.0);
}
void light() {                    // dos tonos con el paso suave, como la tinta de la lámina
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += mix(0.40, 0.70, smoothstep(0.44, 0.56, d)) * mix(0.35, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
