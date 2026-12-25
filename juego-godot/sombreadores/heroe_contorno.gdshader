shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grosor = 0.014;
uniform bool capucha = false;      // lo mismo que en piel_cubos: lo que no se ve tampoco lleva contorno
uniform bool sin_hombrera = false;
varying vec3 reposo;
void vertex() { VERTEX += NORMAL * grosor; reposo = CUSTOM0.xyz; }
void fragment() {
	// con la capucha puesta no se ve la cabeza; con otras hombreras, no se ve la suya
	if (capucha && (reposo.y > 1.50 || (reposo.z < -0.135 && reposo.y > 1.15) || (reposo.y > 1.42 && abs(reposo.x) < 0.2 && length(reposo.xz) > 0.115))) discard;
	if (sin_hombrera && reposo.x > 0.15 && reposo.x < 0.44 && reposo.y > 1.34 && abs(length(reposo.yz - vec2(1.42, 0.0)) - 0.093) < 0.031) discard;
	ALBEDO = vec3(0.016, 0.006, 0.008);
}
