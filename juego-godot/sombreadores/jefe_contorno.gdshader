// Línea oscura alrededor de los jefes. COLOR.r la adelgaza en las piezas pequeñas (dientes, cuerdas, campanas).
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grosor = 0.018;
void vertex() { VERTEX += NORMAL * grosor * COLOR.r; }
void fragment() { ALBEDO = vec3(0.016, 0.006, 0.008); }
