class_name Herramienta
## Los modelos del hacha y del pico, hechos con caras de colores. El mango baja por -y desde la mano y el filo mira a +z.

const MADERA := Color(0.42, 0.24, 0.12)
## Metal de cada nivel: oxidado, hierro limpio y plata.
const METAL := [Color.WHITE, Color(0.40, 0.33, 0.29), Color(0.56, 0.60, 0.66), Color(0.80, 0.90, 1.0)]

static var _hechas := {}


static func malla(que: String, nivel: int) -> ArrayMesh:
	var clave := "%s%d" % [que, nivel]
	if _hechas.has(clave):
		return _hechas[clave]
	var m := Malla.new()
	var metal: Color = METAL[nivel]
	_tubo(m, [0.17, 0.05, -0.30, -0.66], [0.022, 0.017, 0.016, 0.020], MADERA)
	if nivel > 1:
		_tubo(m, [0.175, 0.13], [0.026, 0.026], metal * 0.7)
	_bloque(m, [[-0.045, -0.51, 0.030], [0.04, -0.51, 0.030], [0.04, -0.63, 0.030], [-0.045, -0.63, 0.030]], metal * 0.75)
	if que == "hacha":
		# del ojo al filo: se abre y se afina
		_placa(m, Vector2(0.03, -0.52), Vector2(0.03, -0.62), 0.024, Vector2(0.13, -0.49), Vector2(0.13, -0.66), 0.016, metal * 0.85)
		_placa(m, Vector2(0.13, -0.49), Vector2(0.13, -0.66), 0.016, Vector2(0.215, -0.42), Vector2(0.205, -0.73), 0.008, metal)
		_placa(m, Vector2(0.215, -0.42), Vector2(0.205, -0.73), 0.008, Vector2(0.245, -0.44), Vector2(0.24, -0.70), 0.001, metal * 1.35)
	else:
		for lado: float in [-1.0, 1.0]:
			var antes := [Vector2(lado * 0.03, -0.535), Vector2(lado * 0.03, -0.605), 0.024]
			for i in range(1, 5):
				var z := 0.03 + i * 0.075
				var y := -0.57 + z * z * 0.95
				var g := 0.034 * (1.0 - i / 4.3)
				var ahora := [Vector2(lado * z, y + g), Vector2(lado * z, y - g), 0.024 * (1.0 - i / 4.4)]
				_placa(m, antes[0], antes[1], antes[2], ahora[0], ahora[1], ahora[2], metal * (0.85 + i * 0.12))
				antes = ahora
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if nivel == 3:
		mat.emission_enabled = true
		mat.emission = Color(0.10, 0.14, 0.20)
	mat.next_pass = ShaderMaterial.new()
	mat.next_pass.shader = load("res://sombreadores/heroe_contorno.gdshader")
	mat.next_pass.set_shader_parameter(&"grosor", 0.009)
	_hechas[clave] = m.terminar(mat)
	return _hechas[clave]


static func _tubo(m: Malla, alturas: Array, radios: Array, color: Color) -> void:
	for i in alturas.size() - 1:
		for k in 6:
			var a := Vector2.from_angle(k * TAU / 6.0)
			var b := Vector2.from_angle((k + 1) * TAU / 6.0)
			var y0: float = alturas[i + 1]
			var y1: float = alturas[i]
			var r0: float = radios[i + 1]
			var r1: float = radios[i]
			m.cara(Vector3(b.x * r0, y0, b.y * r0), Vector3(a.x * r0, y0, a.y * r0), Vector3(a.x * r1, y1, a.y * r1), Vector3(b.x * r1, y1, b.y * r1), 0, 1, 1, 0, color * (0.85 + 0.2 * (k % 2)))
	for j: int in [0, alturas.size() - 1]:
		for k in 6:
			var a: Vector2 = Vector2.from_angle(k * TAU / 6.0) * radios[j]
			var b: Vector2 = Vector2.from_angle((k + 1) * TAU / 6.0) * radios[j]
			m.triangulo(Vector3(0, alturas[j], 0), Vector3(b.x, alturas[j], b.y), Vector3(a.x, alturas[j], a.y), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, color)


## Cuatro puntos (z, y, medio grosor) hechos bloque.
static func _bloque(m: Malla, p: Array, color: Color) -> void:
	_placa(m, Vector2(p[0][0], p[0][1]), Vector2(p[3][0], p[3][1]), p[0][2], Vector2(p[1][0], p[1][1]), Vector2(p[2][0], p[2][1]), p[1][2], color)


## Pieza entre dos cantos verticales; cada canto va de "arriba" a "abajo" (z, y) con su medio grosor.
static func _placa(m: Malla, a0: Vector2, a1: Vector2, ga: float, b0: Vector2, b1: Vector2, gb: float, color: Color) -> void:
	var v := func(q: Vector2, x: float) -> Vector3: return Vector3(x, q.y, q.x)
	for s: float in [-1.0, 1.0]:
		_cuadro(m, v.call(a1, ga * s), v.call(b1, gb * s), v.call(b0, gb * s), v.call(a0, ga * s), Vector3(s, 0, 0), color)
	_cuadro(m, v.call(a0, -ga), v.call(b0, -gb), v.call(b0, gb), v.call(a0, ga), Vector3(0, 1, 0), color * 1.15)
	_cuadro(m, v.call(a1, -ga), v.call(b1, -gb), v.call(b1, gb), v.call(a1, ga), Vector3(0, -1, 0), color * 0.7)
	_cuadro(m, v.call(b1, -gb), v.call(b1, gb), v.call(b0, gb), v.call(b0, -gb), Vector3(0, 0, signf(b0.x - a0.x)), color)
	_cuadro(m, v.call(a1, -ga), v.call(a1, ga), v.call(a0, ga), v.call(a0, -ga), Vector3(0, 0, signf(a0.x - b0.x)), color)


## Una cara que mira hacia "fuera", venga como venga el orden de sus esquinas.
static func _cuadro(m: Malla, a: Vector3, b: Vector3, c: Vector3, d: Vector3, fuera: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).dot(fuera) >= 0.0:
		m.cara(a, b, c, d, 0, 1, 1, 0, color)
	else:
		m.cara(d, c, b, a, 0, 1, 1, 0, color)
