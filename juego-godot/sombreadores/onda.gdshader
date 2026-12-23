// Onda de choque: fuego en bandas de color duras.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void fragment() { ALBEDO = floor(COLOR.rgb * 5.0 + 0.5) / 5.0 * vec3(1.5, 1.2, 1.0); }
