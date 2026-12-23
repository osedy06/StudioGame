// Dibujos de pie en el mundo 3D (héroe, vecinos, árboles). Giran con la cámara y reciben luz con volumen.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://sombreadores/pixel_nitido.gdshaderinc"
global uniform float giro_camara;
global uniform float reloj_viento;
uniform sampler2D dibujo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relieve : filter_linear_mipmap, repeat_disable;
uniform bool gira = true;
uniform float viento = 0.0;
uniform float golpe = 0.0;
uniform vec3 color_golpe : source_color = vec3(1.0, 0.25, 0.15);
uniform sampler2D luz : source_color, filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float fuerza_luz = 0.0;

void vertex() {
	float c = gira ? cos(giro_camara) : 1.0, s = gira ? sin(giro_camara) : 0.0;
	mat3 r = mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c));
	float fase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.5;
	VERTEX.x += viento * max(0.0, VERTEX.y) * (sin(reloj_viento * 1.4 + fase + VERTEX.y * 0.6) * 0.03 + sin(reloj_viento * 3.1 + fase * 2.0) * 0.01);
	VERTEX = inverse(mat3(MODEL_MATRIX)) * (r * (mat3(MODEL_MATRIX) * VERTEX));
	NORMAL = r * NORMAL;
	TANGENT = r * TANGENT;
	BINORMAL = r * BINORMAL;
}
void fragment() {
	vec4 t = leer_nitido(dibujo, UV);
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(dibujo, 0));
	vec3 n = texture(relieve, UV).rgb;
	NORMAL_MAP = n;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 1.0;
	EMISSION = color_golpe * golpe + t.rgb * step(0.62, t.r) * step(0.3, t.g) * step(t.b, t.r * 0.85) * fuerza_luz;
}
