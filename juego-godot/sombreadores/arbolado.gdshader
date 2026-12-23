// Árboles y matas en grupo. Como figura.gdshader, pero se abre un claro alrededor del héroe cuando lo taparían.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
global uniform float giro_camara;
global uniform float reloj_viento;
global uniform vec3 pisa_heroe;
uniform sampler2D dibujo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relieve : filter_linear_mipmap, repeat_disable;
uniform float viento = 0.0;
uniform vec3 tinte : source_color = vec3(1.0);
varying float tono;
void vertex() {
	float c = cos(giro_camara), s = sin(giro_camara);
	mat3 r = mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c));
	float fase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.5;
	float alto = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	VERTEX.x += viento * max(0.0, alto) * (sin(reloj_viento * 1.4 + fase + alto * 0.6) * 0.03 + sin(reloj_viento * 3.1 + fase * 2.0) * 0.01) / max(0.1, length(MODEL_MATRIX[0].xyz));
	VERTEX = inverse(mat3(MODEL_MATRIX)) * (r * (mat3(MODEL_MATRIX) * VERTEX));
	NORMAL = r * vec3(0, 0, 1);
	TANGENT = r * vec3(1, 0, 0);
	BINORMAL = vec3(0, 1, 0);
	tono = 0.86 + 0.2 * fract(fase * 3.7);
}
void fragment() {
	vec4 t = leer_nitido(dibujo, UV);
	float hoja = smoothstep(-0.02, 0.06, t.g - t.r); // el tinte es de las hojas: el tronco se queda como es
	ALBEDO = t.rgb * mix(vec3(1.0), tinte, hoja) * tono;
	ALPHA = t.a;
	if (!IN_SHADOW_PASS) {
		vec3 h = (VIEW_MATRIX * vec4(pisa_heroe + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
		if (VERTEX.z > h.z + 0.6) {
			float lejos = length((VERTEX.xy * (h.z / VERTEX.z) - h.xy) * vec2(1.0, 0.85));
			vec2 q = floor(UV * vec2(textureSize(dibujo, 0)) / 2.0);
			if (lejos < 1.25 || (lejos < 1.9 && mod(q.x + q.y, 2.0) < 0.5)) ALPHA = 0.0;
		}
	}
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP = texture(relieve, UV).rgb;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 1.0;
}
