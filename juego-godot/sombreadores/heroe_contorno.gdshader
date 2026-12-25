shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grosor = 0.014;
void vertex() { VERTEX += NORMAL * grosor; }
void fragment() { ALBEDO = vec3(0.016, 0.006, 0.008); }
