class_name Herramienta
## Los modelos del hacha y del pico, hechos con caras de colores. El mango baja por -y desde la mano y el filo mira a +z.

const MADERA := Color(0.42, 0.24, 0.12)
## Metal de cada nivel: oxidado, hierro limpio y plata.
const METAL := [Color.WHITE, Color(0.40, 0.33, 0.29), Color(0.56, 0.60, 0.66), Color(0.80, 0.90, 1.0)]

const CUERO := Color(0.30, 0.17, 0.10)

static var _hechas := {}


static func malla(que: String, nivel: int) -> ArrayMesh:
	var clave := "%s%d" % [que, nivel]
	if _hechas.has(clave):
		return _hechas[clave]
	var m := Malla.new()
	var metal: Color = METAL[nivel]
	if que in ["escoba", "martillo"]: # las que prestan los vecinos
		if que == "escoba":
			_tubo(m, [0.42, 0.05, -0.40, -0.80], [0.017, 0.017, 0.017, 0.018], MADERA)
			_tubo(m, [-0.76, -0.82, -0.96, -1.10], [0.030, 0.058, 0.085, 0.105], Color(0.74, 0.58, 0.28))
			_tubo(m, [-0.80, -0.84], [0.064, 0.072], CUERO)
		else:
			_tubo(m, [0.12, 0.05, -0.20, -0.44], [0.020, 0.017, 0.016, 0.019], MADERA)
			_bloque(m, [[-0.13, -0.40, 0.05], [0.13, -0.40, 0.05], [0.13, -0.51, 0.05], [-0.13, -0.51, 0.05]], metal)
		_hechas[clave] = m.terminar(_material())
		return _hechas[clave]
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
	var mat := _material()
	if nivel == 3:
		mat.emission_enabled = true
		mat.emission = Color(0.10, 0.14, 0.20)
	_hechas[clave] = m.terminar(mat)
	return _hechas[clave]


static func _material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.next_pass = ShaderMaterial.new()
	mat.next_pass.shader = load("res://sombreadores/heroe_contorno.gdshader")
	mat.next_pass.set_shader_parameter(&"grosor", 0.009)
	return mat


## La funda de la espada: cuero con boca y puntera de hierro. La boca queda bajo la guarda y baja por +z.
static func funda() -> ArrayMesh:
	if _hechas.has("funda"):
		return _hechas["funda"]
	var m := Malla.new()
	var tramos := [[0.10, 0.052, 0.024, METAL[2] * 0.8], [0.145, 0.052, 0.024, CUERO], [0.40, 0.048, 0.021, CUERO * 1.25], [0.43, 0.048, 0.021, CUERO],
		[0.82, 0.042, 0.018, METAL[2] * 0.8], [0.93, 0.030, 0.014, METAL[2] * 0.8], [0.985, 0.006, 0.006, METAL[2]]]
	for i in tramos.size() - 1:
		var a: Array = tramos[i]
		var b: Array = tramos[i + 1]
		for k in 6:
			var u := Vector2.from_angle(k * TAU / 6.0)
			var v := Vector2.from_angle((k + 1) * TAU / 6.0)
			m.cara(Vector3(v.y * b[2], v.x * b[1], b[0]), Vector3(u.y * b[2], u.x * b[1], b[0]), Vector3(u.y * a[2], u.x * a[1], a[0]), Vector3(v.y * a[2], v.x * a[1], a[0]),
				0, 1, 1, 0, a[3] * (0.85 + 0.2 * (k % 2)))
	_hechas["funda"] = m.terminar(_material())
	return _hechas["funda"]


## La espada templada: hoja ancha de plata con el alma de cristal y guarda de oro. El puño en el origen y la hoja hacia +z.
static func espada_templada() -> ArrayMesh:
	if _hechas.has("templada"):
		return _hechas["templada"]
	var m := Malla.new()
	var plata: Color = METAL[3]
	var oro := Color(0.86, 0.58, 0.16)
	var cristal := Color(0.25, 0.85, 1.0)
	# hoja: a lo largo, medio ancho y medio grosor
	var tramos := [[0.09, 0.040, 0.013], [0.17, 0.052, 0.014], [0.26, 0.040, 0.013], [0.72, 0.046, 0.011], [0.80, 0.040, 0.010], [0.985, 0.002, 0.002]]
	for i in tramos.size() - 1:
		var a: Array = tramos[i]
		var b: Array = tramos[i + 1]
		for s: float in [-1.0, 1.0]:
			for l: float in [-1.0, 1.0]: # del centro al filo, por las dos caras
				_cuadro(m, Vector3(s * a[2], 0, a[0]), Vector3(0, l * a[1], a[0]), Vector3(0, l * b[1], b[0]), Vector3(s * b[2], 0, b[0]), Vector3(s, 0, 0), plata * (1.0 if l > 0.0 else 0.72))
			if i < 4: # el alma de cristal
				_cuadro(m, Vector3(s * (a[2] + 0.002), -0.011, a[0]), Vector3(s * (a[2] + 0.002), 0.011, a[0]), Vector3(s * (b[2] + 0.002), 0.011, b[0]), Vector3(s * (b[2] + 0.002), -0.011, b[0]), Vector3(s, 0, 0), cristal)
	# guarda con las puntas hacia la hoja, puño y pomo
	var guarda := [[-0.165, 0.125, 0.010], [-0.10, 0.082, 0.020], [0.0, 0.068, 0.026], [0.10, 0.082, 0.020], [0.165, 0.125, 0.010]]
	for i in guarda.size() - 1:
		_viga(m, guarda[i], guarda[i + 1], 0.019, oro)
	_viga(m, [-0.017, -0.045, 0.105], [0.017, -0.045, 0.105], 0.016, Color(0.16, 0.20, 0.42))
	_viga(m, [-0.032, -0.165, 0.022], [0.032, -0.165, 0.022], 0.024, oro)
	_viga(m, [-0.018, 0.070, 0.018], [0.018, 0.070, 0.018], 0.032, cristal)
	var mat := _material()
	mat.emission_enabled = true
	mat.emission = Color(0.04, 0.10, 0.16)
	_hechas["templada"] = m.terminar(mat)
	return _hechas["templada"]


## Barra de sección rectangular entre dos cortes [y, z, medio alto en z], con "x" de medio grosor.
static func _viga(m: Malla, a: Array, b: Array, x: float, color: Color) -> void:
	var p := func(q: Array, s: float, l: float) -> Vector3: return Vector3(s * x, q[0], q[1] + l * q[2])
	for s: float in [-1.0, 1.0]:
		_cuadro(m, p.call(a, s, -1), p.call(b, s, -1), p.call(b, s, 1), p.call(a, s, 1), Vector3(s, 0, 0), color)
		_cuadro(m, p.call(a, -1, s), p.call(b, -1, s), p.call(b, 1, s), p.call(a, 1, s), Vector3(0, 0, s), color * (0.95 + 0.2 * s))
	_cuadro(m, p.call(a, -1, -1), p.call(a, 1, -1), p.call(a, 1, 1), p.call(a, -1, 1), Vector3(0, -1, 0), color * 0.8)
	_cuadro(m, p.call(b, -1, -1), p.call(b, 1, -1), p.call(b, 1, 1), p.call(b, -1, 1), Vector3(0, 1, 0), color * 0.8)


## Escudo redondo de tablas con aro y centro de hierro. Mira hacia +z.
static func escudo() -> ArrayMesh:
	if _hechas.has("escudo"):
		return _hechas["escudo"]
	var m := Malla.new()
	var hierro: Color = METAL[2]
	# radio, altura y color de cada anillo, del centro al borde y vuelta por detrás
	var anillos := [[0.0, 0.075, hierro * 1.2], [0.045, 0.065, hierro], [0.07, 0.032, hierro * 0.7], [0.225, 0.012, Color()], [0.232, 0.024, hierro], [0.275, 0.012, hierro * 0.8],
		[0.275, -0.012, MADERA * 0.6], [0.0, -0.005, MADERA * 0.6]]
	for i in anillos.size() - 1:
		var a: Array = anillos[i]
		var b: Array = anillos[i + 1]
		for k in 16:
			var u := Vector2.from_angle(k * TAU / 16.0)
			var v := Vector2.from_angle((k + 1) * TAU / 16.0)
			var color: Color = a[2]
			if i == 2: # las tablas: vetas rectas de lado a lado
				color = MADERA * (1.25 + 0.3 * (int(floorf((u.x + v.x) * 2.5)) % 2))
			var p := [Vector3(u.x * a[0], u.y * a[0], a[1]), Vector3(u.x * b[0], u.y * b[0], b[1]), Vector3(v.x * b[0], v.y * b[0], b[1]), Vector3(v.x * a[0], v.y * a[0], a[1])]
			if a[0] > 0.0:
				m.triangulo(p[0], p[1], p[3], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, color)
			if b[0] > 0.0:
				m.triangulo(p[1], p[2], p[3], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, color)
			else:
				m.triangulo(p[0], p[1], p[3], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, color)
	_hechas["escudo"] = m.terminar(_material())
	return _hechas["escudo"]


## Remata una prenda: sin aristas entre sus caras y con la luz y la tinta de las láminas.
static func _de_tela(m: Malla) -> ArrayMesh:
	var a := m.terminar(null).surface_get_arrays(0)
	var suma := {}
	for i in a[Mesh.ARRAY_VERTEX].size():
		var p: Vector3 = a[Mesh.ARRAY_VERTEX][i].snapped(Vector3.ONE * 0.001)
		suma[p] = suma.get(p, Vector3.ZERO) + a[Mesh.ARRAY_NORMAL][i]
	for i in a[Mesh.ARRAY_VERTEX].size():
		a[Mesh.ARRAY_NORMAL][i] = suma[a[Mesh.ARRAY_VERTEX][i].snapped(Vector3.ONE * 0.001)].normalized()
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/tela_lisa.gdshader")
	mat.next_pass = ShaderMaterial.new()
	mat.next_pass.shader = load("res://sombreadores/heroe_contorno.gdshader")
	mat.next_pass.set_shader_parameter(&"grosor", 0.006)
	o.surface_set_material(0, mat)
	return o


## Rosca que rodea el cuello: de piel, con mechones, o de tela, lisa.
static func cuello(color: Color, radio: float, grueso: float, de_piel: bool) -> ArrayMesh:
	var clave := "cuello%s" % de_piel
	if _hechas.has(clave):
		return _hechas[clave]
	var m := Malla.new()
	var n := 18
	var p := func(i: int, j: int) -> Vector3:
		var a := i * TAU / n
		var b := j * TAU / 6.0
		var g := grueso * (1.0 + (0.28 if de_piel and (i + j) % 2 == 0 else 0.0))
		var r := radio + cos(b) * g
		return Vector3(sin(a) * r * 1.12, sin(b) * g * 0.8 - 0.03 * cos(a), cos(a) * r)
	for i in n:
		for j in 6:
			m.cara(p.call(i, j), p.call(i + 1, j), p.call(i + 1, (j + 1) % 6), p.call(i, (j + 1) % 6), 0, 1, 1, 0, color)
	_hechas[clave] = _de_tela(m)
	return _hechas[clave]


## La capucha de los harapos: levantada, picuda y con la cara a oscuras. En las medidas del cuerpo en reposo.
static func capucha() -> ArrayMesh:
	if _hechas.has("capucha"):
		return _hechas["capucha"]
	var m := Malla.new()
	# altura, radio, centro en z y medio ancho de la boca
	var gordo := [[1.43, 0.175, -0.01, 0.0], [1.49, 0.160, 0.0, 0.0], [1.525, 0.158, 0.005, 0.060], [1.58, 0.162, 0.01, 0.092], [1.65, 0.166, 0.01, 0.098], [1.72, 0.162, 0.005, 0.082],
		[1.785, 0.146, 0.0, 0.045], [1.83, 0.124, -0.01, 0.0], [1.885, 0.084, -0.03, 0.0], [1.925, 0.042, -0.065, 0.0], [1.93, 0.004, -0.115, 0.0]]
	var aros := [gordo[0]]
	for j in range(1, gordo.size()):
		for k in range(1, 5):
			aros.append(range(4).map(func(q: int) -> float: return lerpf(gordo[j - 1][q], gordo[j][q], k / 4.0)))
	var n := 96
	var boca := func(i: int, j: int) -> bool:
		var a := absf(wrapf(i * TAU / n, -PI, PI))
		return a < PI / 2 and sin(a) * aros[j][1] < aros[j][3]
	var p := func(i: int, j: int) -> Vector3:
		var a := i * TAU / n
		var q: Array = aros[j]
		var z: float = cos(a) * q[1] * (1.12 if cos(a) > 0.0 else 1.0) + q[2]
		return Vector3(sin(a) * q[1], q[0], 0.075 if boca.call(i, j) else z)
	for j in aros.size() - 1:
		for i in n:
			var dentro: bool = boca.call(i, j) or boca.call(i + 1, j) or boca.call(i, j + 1) or boca.call(i + 1, j + 1)
			var color := Color(0.012, 0.008, 0.016) if dentro else Color(0.225, 0.18, 0.18)
			m.cara(p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1), 0, 1, 1, 0, color)
	_hechas["capucha"] = _de_tela(m)
	return _hechas["capucha"]


## Lo único que se ve dentro de la capucha.
static func ojos_de_capucha() -> ArrayMesh:
	if _hechas.has("ojos"):
		return _hechas["ojos"]
	var m := Malla.new()
	for l: float in [-1.0, 1.0]:
		var c := func(x: float, y: float) -> Vector3: return Vector3(l * x, y, 0.090)
		_cuadro(m, c.call(0.022, 1.640), c.call(0.045, 1.638), c.call(0.068, 1.664), c.call(0.040, 1.658), Vector3.BACK, Color(0.75, 0.38, 1.0))
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color(0.72, 0.34, 1.0)
	luz.emission_enabled = true
	luz.emission = Color(0.62, 0.22, 1.0)
	luz.emission_energy_multiplier = 1.6
	luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	_hechas["ojos"] = m.terminar(luz)
	return _hechas["ojos"]


## Paño sobre los hombros, con el borde a tiras. En las medidas del cuerpo en reposo.
static func manto() -> ArrayMesh:
	if _hechas.has("manto"):
		return _hechas["manto"]
	var m := Malla.new()
	var aros := [[1.215, 0.300, 0.190], [1.33, 0.292, 0.178], [1.41, 0.262, 0.158], [1.465, 0.190, 0.135], [1.50, 0.120, 0.115]]
	var n := 36
	var p := func(i: int, j: int) -> Vector3:
		var a := i * TAU / n
		var tira: float = 0.0 if j > 0 else [0.0, 0.055, 0.02, 0.085][posmod(i, 4)]
		return Vector3(sin(a) * aros[j][1], aros[j][0] + tira + 0.02 * sin(a * 3.0) * float(j < 3), cos(a) * aros[j][2] - 0.01)
	for j in aros.size() - 1:
		for i in n:
			m.cara(p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1), 0, 1, 1, 0, Color(0.20, 0.16, 0.165))
	_hechas["manto"] = _de_tela(m)
	return _hechas["manto"]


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
