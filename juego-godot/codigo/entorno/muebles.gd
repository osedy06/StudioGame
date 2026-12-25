class_name Muebles
## Los objetos hechos por la mano del hombre, con volumen y quietos en el mundo. Figura y Bicho los usan en lugar del dibujo
## del mismo nombre. El frente mira al sur (+z). Los tamaños están hechos para el "alto" de TALLAS y se escalan con él.

## nombre: [alto para el que está hecho, planta que estorba (ancho, fondo); sin ella vale el radio de siempre]
const TALLAS := {
	"puesto": [3.1, Vector2(2.3, 1.15)], "banco": [1.35, Vector2(1.6, 0.55)], "cartel": [1.6], "farol": [3.3], "columna": [3.4],
	"tumba": [1.3, Vector2(1.3, 0.8)], "ataud": [1.5, Vector2(1.6, 0.75)], "ataud_abierto": [1.5, Vector2(1.6, 0.75)],
	"trono": [3.6, Vector2(2.3, 1.9)], "estatua": [2.6], "estandarte": [2.6], "cofre": [1.0], "cofre_abierto": [1.0], "antorcha": [1.5],
	"verja": [3.3], "rocas": [1.5], "hoguera": [0.95], "muneco": [1.9],
	"barca": [1.1, Vector2(3.3, 1.3)], "amarre": [1.5], "tronco_hueco": [2.2], "farol_pantano": [3.2], "palafito": [4.6, Vector2(3.7, 3.4)],
	"tocon": [0.8]}

const TABLA := Color("a8743f")
const TABLON := Color("80522e")
const HIERRO := Color("4c5060")
const PIEDRA := Color("9b998c")
const ORO := Color("d9a441")
const MOJADA := Color("6b5138")          ## la madera del pantano
const MUSGO := Color("5f6b33")
const SOGA := Color("a08a5c")

static var _hechas := {}


## El mueble que corresponde a un dibujo, o "" si sigue siendo un dibujo.
static func de_dibujo(dibujo: Texture2D) -> String:
	if not dibujo or not (dibujo.resource_path.begins_with("res://arte/objetos/") or dibujo.resource_path == "res://arte/criaturas/tocon.png"):
		return ""
	var n := dibujo.resource_path.get_file().get_basename()
	return n if n in TALLAS else ""


static func escala(nombre: String, alto: float) -> float:
	return alto / TALLAS[nombre][0]


static func planta(nombre: String) -> Vector2:
	return TALLAS[nombre][1] if nombre != "" and TALLAS[nombre].size() > 1 else Vector2.ZERO


static func malla(nombre: String) -> ArrayMesh:
	if nombre == "tocon" and nombre not in _hechas: # viene modelado, como las criaturas
		var modelo: ModeloJefe = load("res://modelos/jefes/tocon.tres")
		_hechas[nombre] = modelo.malla.duplicate()
		_hechas[nombre].surface_set_material(0, modelo.material)
	if nombre not in _hechas:
		var o := Carpintero.new()
		match nombre:
			"puesto": _puesto(o)
			"banco": _banco(o)
			"cartel": _cartel(o)
			"farol": _farol(o)
			"columna": _columna(o)
			"tumba": _tumba(o)
			"ataud": _ataud(o, false)
			"ataud_abierto": _ataud(o, true)
			"trono": _trono(o)
			"estatua": _estatua(o)
			"estandarte": _estandarte(o)
			"cofre": _cofre(o, false)
			"cofre_abierto": _cofre(o, true)
			"antorcha": _antorcha(o)
			"verja": _verja(o)
			"rocas": _rocas(o)
			"hoguera": _hoguera(o)
			"muneco": _muneco(o)
			"barca": _barca(o)
			"amarre": _amarre(o)
			"tronco_hueco": _tronco_hueco(o)
			"farol_pantano": _farol_pantano(o)
			"palafito": _palafito(o)
		var m := ShaderMaterial.new()
		m.shader = load("res://sombreadores/mueble.gdshader")
		_hechas[nombre] = o.terminar(m)
	return _hechas[nombre]


static func _puesto(o: Carpintero) -> void:
	for i in 10: # tablas del mostrador, por los cuatro lados
		var x := -1.05 + i * 0.21
		o.de(TABLA.darkened(0.1 * (i % 3)), Carpintero.MADERA).caja(Vector3(x, 0, 0.42), Vector3(x + 0.205, 0.82, 0.48))
		o.caja(Vector3(x, 0, -0.48), Vector3(x + 0.205, 0.82, -0.42))
	for i in 4:
		var z := -0.42 + i * 0.21
		for s: float in [-1.05, 0.99]:
			o.de(TABLA.darkened(0.1 * (i % 2)), Carpintero.MADERA).caja(Vector3(s, 0, z), Vector3(s + 0.06, 0.82, z + 0.205))
	o.de(TABLA.lightened(0.12), Carpintero.MADERA).caja(Vector3(-1.15, 0.82, -0.57), Vector3(1.15, 0.91, 0.57))
	for x: float in [-1.03, 1.03]:
		o.de(TABLON, Carpintero.MADERA).caja(Vector3(x - 0.05, 0.9, -0.53), Vector3(x + 0.05, 2.5, -0.43))
		o.caja(Vector3(x - 0.05, 0.9, 0.43), Vector3(x + 0.05, 2.05, 0.53))
		o.viga(Vector3(x, 2.4, -0.48), Vector3(x, 1.92, 0.48), 0.07, 0.07)
	o.viga(Vector3(-1.1, 2.0, 0.48), Vector3(1.1, 2.0, 0.48), 0.07, 0.07)
	o.viga(Vector3(-1.1, 2.48, -0.48), Vector3(1.1, 2.48, -0.48), 0.07, 0.07)
	# el toldo cae en curva, a rayas, y acaba en ondas
	var ancho := 2.5 / 9
	for i in 9:
		var x0 := -1.25 + i * ancho
		var x1 := x0 + ancho
		var c := Color("c93f38") if i % 2 == 0 else Color("ece3cb")
		var linea: Array[Vector3] = []
		for k in 7:
			var u := k / 6.0
			linea.append(Vector3(0, lerpf(2.7, 2.06, u) - sin(u * PI) * 0.13, lerpf(-0.62, 0.72, u)))
		for k in 6:
			var a := linea[k]
			var b := linea[k + 1]
			var n := Vector3(0, a.z - b.z, b.y - a.y).normalized() * -0.025
			var dx := Vector3(x0, 0, 0)
			var dy := Vector3(x1, 0, 0)
			o.de(c, Carpintero.TELA).cara(b + dx + n, b + dy + n, a + dy + n, a + dx + n, [], false)
			o.de(c.darkened(0.3), Carpintero.TELA).cara(a + dx, a + dy, b + dy, b + dx, [], false)
			for s: float in ([x0] if i == 0 else []) + ([x1] if i == 8 else []): # el canto de los lados
				var e := Vector3(s, 0, 0)
				if s < 0:
					o.cara(a + e, b + e, b + e + n, a + e + n, [], false)
				else:
					o.cara(b + e, a + e, a + e + n, b + e + n, [], false)
		var onda := PackedVector2Array([Vector2(x0, 0.0), Vector2(x0, -0.16), Vector2(x0 + ancho * 0.25, -0.24), Vector2(x0 + ancho * 0.5, -0.27), Vector2(x0 + ancho * 0.75, -0.24), Vector2(x1, -0.16), Vector2(x1, 0.0)])
		for f: Vector2 in [Vector2(2.09, 0.7), Vector2(2.73, -0.64)]:
			o.t = Transform3D(Basis(), Vector3(0, f.x, f.y))
			o.de(c.darkened(0.08), Carpintero.TELA).recorte(onda, 0.0, 0.025)
		o.t = Transform3D.IDENTITY
	# lo que se vende
	var y := 0.91
	o.de(Color("c79a55"), Carpintero.MADERA)
	o.caja(Vector3(0.3, y, -0.3), Vector3(0.9, y + 0.2, -0.26))
	o.caja(Vector3(0.3, y, 0.1), Vector3(0.9, y + 0.2, 0.14))
	o.caja(Vector3(0.3, y, -0.26), Vector3(0.34, y + 0.2, 0.1))
	o.caja(Vector3(0.86, y, -0.26), Vector3(0.9, y + 0.2, 0.1))
	for i in 12:
		o.de([Color("c0392f"), Color("d98a2b"), Color("8f9c3a"), Color("d9b53c")][(i * 7) % 4], Carpintero.TELA)
		o.bola(Vector3(0.42 + (i % 4) * 0.12, y + 0.18 + (0.04 if i % 3 else 0.0), -0.19 + (i / 4) * 0.12), Vector3.ONE * 0.075, 7)
	o.de(Color("b8332f"), Carpintero.TELA).bola(Vector3(-0.05, y + 0.08, 0.1), Vector3(0.15, 0.12, 0.13))
	for i in 3:
		o.de(Color("7f9ab5").lightened(i * 0.14), Carpintero.TELA).caja(Vector3(-0.78 + i * 0.03, y + i * 0.05, -0.05), Vector3(-0.36 - i * 0.02, y + 0.05 + i * 0.05, 0.32 - i * 0.02))
	o.de(TABLON, Carpintero.MADERA).caja(Vector3(-0.85, y, -0.45), Vector3(-0.5, y + 0.26, -0.18))


static func _banco(o: Carpintero) -> void:
	for x: float in [-0.66, 0.66]:
		o.de(TABLON, Carpintero.MADERA).viga(Vector3(x, 0, 0.22), Vector3(x, 0.42, 0.18), 0.09, 0.09)
		o.viga(Vector3(x, 0, -0.26), Vector3(x, 0.44, -0.2), 0.09, 0.09)
		o.viga(Vector3(x, 0.42, -0.2), Vector3(x, 1.05, -0.32), 0.09, 0.07)
		o.viga(Vector3(x, 0.4, -0.24), Vector3(x, 0.4, 0.24), 0.07, 0.07)
	for i in 3:
		o.de(TABLA.darkened(0.08 * i), Carpintero.MADERA).caja(Vector3(-0.82, 0.43, 0.09 - i * 0.165), Vector3(0.82, 0.49, 0.245 - i * 0.165))
	for i in 2:
		var y := 0.62 + i * 0.22
		o.de(TABLA.darkened(0.06 * i), Carpintero.MADERA).viga(Vector3(-0.82, y, -0.2 - i * 0.04), Vector3(0.82, y, -0.2 - i * 0.04), 0.17, 0.045)


static func _cartel(o: Carpintero) -> void:
	o.de(TABLON, Carpintero.MADERA).caja(Vector3(-0.065, -0.1, -0.065), Vector3(0.065, 1.5, 0.065))
	o.viga(Vector3(0, 1.5, 0), Vector3(0, 1.58, 0), 0.13, 0.13, 0.3)
	for f: Array in [[1.24, 1.0, 0.09], [0.86, -1.0, -0.07]]:
		var s: float = f[1]
		var p := PackedVector2Array([Vector2(-0.34, -0.14), Vector2(0.36, -0.14), Vector2(0.54, 0.0), Vector2(0.36, 0.14), Vector2(-0.34, 0.14)])
		o.t = Transform3D(Basis(Vector3.BACK, f[2]) * Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, f[0], 0.09 * s))
		o.de(TABLA, Carpintero.MADERA).recorte(p, -0.03, 0.03)
		for lado: float in [-1.0, 1.0]: # renglones tallados: no se leen desde lejos
			for i in 2:
				o.de(TABLON.darkened(0.35), Carpintero.MADERA).caja(Vector3(-0.24, 0.03 - i * 0.09, lado * 0.032 - 0.004), Vector3(0.3 - i * 0.14, 0.055 - i * 0.09, lado * 0.032 + 0.004))
	o.t = Transform3D.IDENTITY


static func _farol(o: Carpintero) -> void:
	o.de(HIERRO, Carpintero.METAL)
	o.torno([[0.24, 0.0], [0.24, 0.1], [0.19, 0.16], [0.15, 0.22], [0.115, 0.62], [0.14, 0.66], [0.14, 0.72], [0.055, 0.78], [0.05, 2.95], [0.09, 2.98], [0.09, 3.04], [0.04, 3.08], [0.07, 3.16], [0.0, 3.32]], 10)
	o.viga(Vector3(0, 2.78, 0), Vector3(0.74, 2.78, 0), 0.05, 0.05)
	o.viga(Vector3(0.04, 2.4, 0), Vector3(0.36, 2.76, 0), 0.035, 0.035)
	o.viga(Vector3(0.74, 2.78, 0), Vector3(0.8, 2.88, 0), 0.045, 0.045)
	o.viga(Vector3(0.62, 2.78, 0), Vector3(0.62, 2.62, 0), 0.03, 0.03)
	_mover(o, Vector3(0.62, 0, 0))
	o.torno([[0.0, 2.4], [0.27, 2.4], [0.25, 2.45], [0.1, 2.58], [0.05, 2.6], [0.0, 2.64]], 6)
	o.torno([[0.0, 1.98], [0.08, 1.98], [0.17, 2.04], [0.17, 2.08], [0.0, 2.08]], 6)
	for i in 6:
		var g := i * TAU / 6
		o.viga(Vector3(sin(g) * 0.155, 2.06, cos(g) * 0.155), Vector3(sin(g) * 0.215, 2.42, cos(g) * 0.215), 0.03, 0.03)
	o.de(Color("ffcf6e"), Carpintero.CRISTAL).torno([[0.14, 2.08], [0.2, 2.4]], 6)
	o.t = Transform3D.IDENTITY


static func _mover(o: Carpintero, a: Vector3) -> void:
	o.t = Transform3D(Basis(), a)


static func _columna(o: Carpintero) -> void:
	o.de(PIEDRA, Carpintero.PIEDRA)
	o.caja(Vector3(-0.5, 0, -0.5), Vector3(0.5, 0.24, 0.5))
	o.torno([[0.46, 0.24], [0.48, 0.31], [0.44, 0.38], [0.38, 0.4], [0.4, 0.46], [0.34, 0.54], [0.33, 1.15]], 14)
	o.de(PIEDRA.darkened(0.45), Carpintero.PIEDRA).torno([[0.325, 1.15], [0.325, 1.17]], 14)
	o.de(PIEDRA.lightened(0.04), Carpintero.PIEDRA).torno([[0.33, 1.17], [0.32, 1.95]], 14)
	o.de(PIEDRA.darkened(0.45), Carpintero.PIEDRA).torno([[0.315, 1.95], [0.315, 1.97]], 14)
	o.de(PIEDRA, Carpintero.PIEDRA).torno([[0.32, 1.97], [0.31, 2.68], [0.36, 2.71], [0.36, 2.77], [0.32, 2.8], [0.37, 2.95], [0.46, 3.05]], 14)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			o.bola(Vector3(x * 0.36, 2.96, z * 0.36), Vector3(0.12, 0.12, 0.12), 8)
	o.caja(Vector3(-0.5, 3.04, -0.5), Vector3(0.5, 3.2, 0.5))
	o.pedrusco(Vector3(0.62, 0, 0.35), Vector3(0.14, 0.13, 0.12), 3)


## Caja de piedra con zócalo y paneles hundidos.
static func _arca(o: Carpintero, w: float, h: float, d: float) -> void:
	o.caja(Vector3(-w / 2, 0, -d / 2), Vector3(w / 2, h * 0.16, d / 2))
	o.caja(Vector3(-w * 0.46, h * 0.16, -d * 0.45), Vector3(w * 0.46, h * 0.84, d * 0.45))
	o.caja(Vector3(-w / 2, h * 0.84, -d / 2), Vector3(w / 2, h, d / 2))
	for s: float in [-1.0, 1.0]:
		o.caja(Vector3(-w * 0.36, h * 0.3, s * d * 0.455 - 0.02), Vector3(w * 0.36, h * 0.7, s * d * 0.455 + 0.02))
		o.caja(Vector3(s * w * 0.465 - 0.02, h * 0.3, -d * 0.32), Vector3(s * w * 0.465 + 0.02, h * 0.7, d * 0.32))


static func _tumba(o: Carpintero) -> void:
	_arca(o.de(PIEDRA, Carpintero.PIEDRA), 1.36, 0.72, 0.86)
	o.de(PIEDRA.lightened(0.1), Carpintero.PIEDRA)
	o.caja(Vector3(-0.52, 0.72, -0.05), Vector3(0.3, 0.76, 0.05))
	o.caja(Vector3(-0.3, 0.72, -0.24), Vector3(-0.2, 0.76, 0.24))
	for i in 9: # corona de flores secas
		var g := i * TAU / 9
		o.de(Color("8d3f35") if i % 3 == 0 else (Color("c9b489") if i % 3 == 1 else Color("5d6b3a")), Carpintero.TELA)
		o.bola(Vector3(0.38 + sin(g) * 0.15, 0.76, 0.12 + cos(g) * 0.15), Vector3(0.06, 0.05, 0.06), 6)


static func _hexagono(k := 1.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.8, -0.2), Vector2(0.42, -0.38), Vector2(0.8, -0.24), Vector2(0.8, 0.24), Vector2(0.42, 0.38), Vector2(-0.8, 0.2)]:
		p.append(v * k)
	return p


static func _ataud(o: Carpintero, abierto: bool) -> void:
	var tono := PIEDRA if abierto else Color("7d5a43")
	var de := Carpintero.PIEDRA if abierto else Carpintero.MADERA
	var tumbado := Basis(Vector3.RIGHT, -PI / 2)  # lo que se recorta de pie, echado con el frente hacia arriba
	o.t = Transform3D(tumbado, Vector3.ZERO)
	o.de(tono.darkened(0.12), de).recorte(_hexagono(1.05), 0.0, 0.08)
	if not abierto:
		o.de(tono, de).recorte(_hexagono(0.97), 0.08, 0.46)
		o.de(tono.lightened(0.06), de).recorte(_hexagono(1.05), 0.46, 0.54)
		o.recorte(_hexagono(0.86), 0.54, 0.6)
	else:
		var fuera := _hexagono(1.0)
		var dentro := _hexagono(0.86)
		for i in 6: # paredes huecas
			var a := fuera[i]
			var b := fuera[(i + 1) % 6]
			var c := dentro[(i + 1) % 6]
			var d := dentro[i]
			o.de(tono, de).recorte(PackedVector2Array([a, b, c, d]), 0.08, 0.5)
		o.de(Color("2a2026"), Carpintero.TELA).recorte(_hexagono(0.86), 0.08, 0.2)
		o.t = Transform3D.IDENTITY
		for i in 4:
			o.de(Color("8d7f6a").darkened(0.08 * i), Carpintero.TELA).bola(Vector3(-0.1 + i * 0.2, 0.24, 0.02 * (i % 2)), Vector3(0.17, 0.12, 0.22), 7)
		o.de(Color("b3a382"), Carpintero.TELA).caja(Vector3(0.3, 0.2, 0.385), Vector3(0.5, 0.53, 0.42))
		# la tapa, corrida hacia los pies y caída por detrás
		o.t = Transform3D(Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, -0.3) * tumbado, Vector3(-0.38, 0.56, -0.2))
		o.de(tono.lightened(0.05), de).recorte(_hexagono(1.05), 0.0, 0.07)
		o.recorte(_hexagono(0.86), 0.07, 0.11)
	var y := 0.11 if abierto else 0.6
	o.de(tono.lightened(0.16), de)
	o.recorte(PackedVector2Array([Vector2(-0.4, -0.04), Vector2(0.5, -0.04), Vector2(0.5, 0.04), Vector2(-0.4, 0.04)]), y, y + 0.03)
	o.recorte(PackedVector2Array([Vector2(0.17, -0.2), Vector2(0.25, -0.2), Vector2(0.25, 0.2), Vector2(0.17, 0.2)]), y, y + 0.03)
	o.t = Transform3D.IDENTITY
	if not abierto:
		for x: float in [-0.5, 0.42]:
			var h := 0.26 if x < 0 else 0.4
			o.de(HIERRO, Carpintero.METAL).caja(Vector3(x - 0.05, 0.06, -h), Vector3(x + 0.05, 0.62, h))


static func _trono(o: Carpintero) -> void:
	o.de(PIEDRA, Carpintero.PIEDRA)
	o.caja(Vector3(-1.2, 0, -0.95), Vector3(1.2, 0.2, 1.0))
	o.caja(Vector3(-1.0, 0.2, -0.9), Vector3(1.0, 0.4, 0.74))
	o.caja(Vector3(-0.56, 0.4, -0.6), Vector3(0.56, 0.86, 0.42))
	o.de(PIEDRA.lightened(0.07), Carpintero.PIEDRA).caja(Vector3(-0.58, 0.86, -0.6), Vector3(0.58, 0.96, 0.48))
	for s: float in [-1.0, 1.0]:
		o.t = Transform3D(Basis(), Vector3(s * 0.72, 0, 0))
		o.de(PIEDRA, Carpintero.PIEDRA).caja(Vector3(-0.13, 0.4, 0.26), Vector3(0.13, 1.25, 0.52))
		o.caja(Vector3(-0.09, 0.4, -0.55), Vector3(0.09, 1.25, 0.26))
		o.de(PIEDRA.lightened(0.07), Carpintero.PIEDRA).caja(Vector3(-0.17, 1.25, -0.55), Vector3(0.17, 1.4, 0.58))
		o.de(PIEDRA, Carpintero.PIEDRA).caja(Vector3(-0.14, 0.4, -0.88), Vector3(0.14, 2.45, -0.6))
		o.caja(Vector3(-0.18, 2.45, -0.92), Vector3(0.18, 2.58, -0.56))
		o.viga(Vector3(0, 2.58, -0.74), Vector3(0, 3.1, -0.74), 0.22, 0.22, 0.05)
	o.t = Transform3D.IDENTITY
	o.de(PIEDRA, Carpintero.PIEDRA).recorte(_ojiva(0.6, 0.9, 2.2, 3.35), -0.86, -0.62)
	o.de(PIEDRA.darkened(0.22), Carpintero.PIEDRA).recorte(_ojiva(0.46, 0.98, 2.15, 3.1), -0.62, -0.6)
	o.de(PIEDRA.lightened(0.05), Carpintero.PIEDRA)
	for s: float in [-1.0, 1.0]:
		o.viga(Vector3(s * 0.44, 1.95, -0.59), Vector3(s * 0.2, 2.3, -0.59), 0.05, 0.05)
		o.viga(Vector3(s * 0.2, 2.3, -0.59), Vector3(0, 1.95, -0.59), 0.05, 0.05)
	for v: Vector2 in [Vector2(0, 0.12), Vector2(0.12, 0), Vector2(0, -0.12), Vector2(-0.12, 0)]:
		o.bola(Vector3(v.x, 2.62 + v.y, -0.6), Vector3(0.09, 0.09, 0.04), 8)


## Arco apuntado de medio ancho "w", de y0 a la punta.
static func _ojiva(w: float, y0: float, y1: float, punta: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-w, y0), Vector2(w, y0)])
	for i in 7:
		var u := i / 6.0
		p.append(Vector2(w * cos(u * PI / 2), y1 + (punta - y1) * pow(u, 0.8)))
	for i in range(5, -1, -1):
		var u := i / 6.0
		p.append(Vector2(-w * cos(u * PI / 2), y1 + (punta - y1) * pow(u, 0.8)))
	return p


## Un rey sin cabeza, con su capa; la cabeza está a sus pies.
static func _estatua(o: Carpintero) -> void:
	_arca(o.de(PIEDRA, Carpintero.PIEDRA), 1.05, 0.72, 0.95)
	o.de(PIEDRA.lightened(0.05), Carpintero.PIEDRA)
	o.t = Transform3D(Basis(), Vector3(0.1, 0.72, -0.08))
	for s: float in [-1.0, 1.0]: # piernas y botas
		o.tubo(Vector3(s * 0.12, 0.06, 0.0), Vector3(s * 0.13, 0.42, 0.03), 0.07, 0.085)
		o.tubo(Vector3(s * 0.13, 0.42, 0.03), Vector3(s * 0.1, 0.8, 0.0), 0.085, 0.11)
		o.bola(Vector3(s * 0.13, 0.42, 0.06), Vector3(0.08, 0.08, 0.07))
		o.bola(Vector3(s * 0.13, 0.05, 0.08), Vector3(0.075, 0.06, 0.15))
	o.torno([[0.27, 0.5], [0.24, 0.66], [0.2, 0.86], [0.21, 0.9], [0.21, 0.95], [0.2, 0.98], [0.25, 1.2], [0.27, 1.32], [0.2, 1.43], [0.1, 1.47], [0.09, 1.52], [0.0, 1.5]], 12, 0.7)
	for s: float in [-1.0, 1.0]:
		o.bola(Vector3(s * 0.29, 1.32, 0), Vector3(0.12, 0.12, 0.12))
	o.tubo(Vector3(-0.31, 1.3, 0), Vector3(-0.42, 1.03, 0.08), 0.085, 0.075)
	o.tubo(Vector3(-0.42, 1.03, 0.08), Vector3(-0.47, 0.98, 0.26), 0.075, 0.065)
	o.tubo(Vector3(0.31, 1.3, 0), Vector3(0.4, 1.0, 0.02), 0.085, 0.075)
	o.tubo(Vector3(0.4, 1.0, 0.02), Vector3(0.22, 0.88, 0.18), 0.075, 0.06)
	o.bola(Vector3(0.2, 0.87, 0.2), Vector3(0.07, 0.06, 0.06))
	# la capa: envuelve la espalda y cae en pliegues
	o.de(PIEDRA.darkened(0.1), Carpintero.PIEDRA)
	for i in 8:
		var g0 := lerpf(1.45, TAU - 1.45, i / 8.0)
		var g1 := lerpf(1.45, TAU - 1.45, (i + 1) / 8.0)
		var alturas := [[0.44, 0.04], [0.36, 0.7], [0.37, 1.3], [0.24, 1.46]]
		for k in 3:
			var v := []
			for e: Vector2i in [Vector2i(0, k), Vector2i(1, k), Vector2i(1, k + 1), Vector2i(0, k + 1)]:
				var g := g0 if e.x == 0 else g1
				var r: float = alturas[e.y][0] * (1.0 + (0.09 if (i + e.x) % 2 else -0.06) * (1.0 if e.y < 2 else 0.2))
				v.append(Vector3(sin(g) * r, alturas[e.y][1], cos(g) * r * 0.72))
			o.cara(v[0], v[1], v[2], v[3], [], false)
			o.cara(v[1] * Vector3(0.94, 1, 0.94), v[0] * Vector3(0.94, 1, 0.94), v[3] * Vector3(0.94, 1, 0.94), v[2] * Vector3(0.94, 1, 0.94), [], false)
	# la cabeza coronada
	o.t = Transform3D(Basis.from_euler(Vector3(0.1, -0.5, 1.2)), Vector3(-0.3, 0.88, 0.26))
	o.de(PIEDRA.lightened(0.08), Carpintero.PIEDRA).bola(Vector3.ZERO, Vector3(0.15, 0.2, 0.17), 9)
	o.bola(Vector3(0, -0.03, 0.17), Vector3(0.03, 0.05, 0.04), 6)
	for s: float in [-1.0, 1.0]:
		o.de(PIEDRA.darkened(0.5), Carpintero.PIEDRA).bola(Vector3(s * 0.06, 0.03, 0.15), Vector3(0.03, 0.02, 0.03), 6)
	o.de(PIEDRA, Carpintero.PIEDRA).torno([[0.15, 0.1], [0.17, 0.12], [0.18, 0.2], [0.13, 0.2]], 10)
	for i in 6:
		var g := i * TAU / 6
		o.viga(Vector3(sin(g) * 0.165, 0.19, cos(g) * 0.165), Vector3(sin(g) * 0.19, 0.32, cos(g) * 0.19), 0.07, 0.04, 0.1)
	o.t = Transform3D.IDENTITY


static func _estandarte(o: Carpintero) -> void:
	o.de(HIERRO, Carpintero.METAL).viga(Vector3(-0.92, 2.5, 0), Vector3(0.92, 2.5, 0), 0.045, 0.045)
	for s: float in [-1.0, 1.0]:
		o.viga(Vector3(s * 0.92, 2.5, 0), Vector3(s * 1.04, 2.5, 0), 0.1, 0.1, 0.05)
		o.viga(Vector3(s * 0.8, 2.5, 0), Vector3(s * 0.8, 0.0, -0.06), 0.045, 0.045)  # se tiene de pie solo
		o.caja(Vector3(s * 0.8 - 0.06, 0, -0.26), Vector3(s * 0.8 + 0.06, 0.05, 0.2))
	var tela := PackedVector2Array([Vector2(-0.7, 2.42), Vector2(-0.68, 0.75), Vector2(-0.56, 0.62), Vector2(-0.45, 0.8), Vector2(-0.3, 0.6), Vector2(-0.14, 0.62), Vector2(0.0, 0.3), Vector2(0.14, 0.6), Vector2(0.3, 0.55), Vector2(0.42, 0.78), Vector2(0.55, 0.58), Vector2(0.68, 0.72), Vector2(0.7, 2.42)])
	o.de(Color("8a2632"), Carpintero.TELA).recorte(tela, -0.02, 0.02)
	for x: float in [-0.55, -0.18, 0.18, 0.55]:
		o.caja(Vector3(x - 0.06, 2.4, -0.04), Vector3(x + 0.06, 2.55, 0.04))
	o.de(ORO, Carpintero.TELA)
	for l: float in [-1.0, 1.0]: # lo bordado, por las dos caras
		var z := l * 0.024
		for s: float in [-1.0, 1.0]:
			o.caja(Vector3(s * 0.62 - 0.02, 0.85, z - 0.006), Vector3(s * 0.62 + 0.02, 2.34, z + 0.006))
			o.viga(Vector3(s * 0.26, 1.72, z), Vector3(s * 0.4, 1.35, z), 0.05, 0.012)
			o.viga(Vector3(s * 0.4, 1.35, z), Vector3(s * 0.16, 1.05, z), 0.05, 0.012)
		o.caja(Vector3(-0.62, 2.3, z - 0.006), Vector3(0.62, 2.34, z + 0.006))
		o.recorte(PackedVector2Array([Vector2(0, 1.08), Vector2(0.22, 1.32), Vector2(0.22, 1.66), Vector2(-0.22, 1.66), Vector2(-0.22, 1.32)]), z - 0.006, z + 0.006)
		o.recorte(PackedVector2Array([Vector2(-0.16, 1.78), Vector2(0.16, 1.78), Vector2(0.22, 2.02), Vector2(0.09, 1.9), Vector2(0, 2.08), Vector2(-0.09, 1.9), Vector2(-0.22, 2.02)]), z - 0.006, z + 0.006)
	o.de(Color("6e1b28"), Carpintero.TELA)
	for l: float in [-1.0, 1.0]:
		o.recorte(PackedVector2Array([Vector2(0, 1.16), Vector2(0.16, 1.34), Vector2(0.16, 1.6), Vector2(-0.16, 1.6), Vector2(-0.16, 1.34)]), l * 0.032 - 0.004, l * 0.032 + 0.004)


static func _cofre(o: Carpintero, abierto: bool) -> void:
	var w := 0.44
	o.de(TABLA, Carpintero.MADERA)
	o.caja(Vector3(-w, 0.03, 0.24), Vector3(w, 0.42, 0.3))
	o.caja(Vector3(-w, 0.03, -0.3), Vector3(w, 0.42, -0.24))
	for s: float in [-1.0, 1.0]:
		o.caja(Vector3(minf(s * w, s * (w - 0.06)), 0.03, -0.24), Vector3(maxf(s * w, s * (w - 0.06)), 0.42, 0.24))
	o.de(Color("2b1b14"), Carpintero.MADERA).caja(Vector3(-w + 0.06, 0.03, -0.24), Vector3(w - 0.06, 0.12, 0.24))
	var gris := Color("8f96a6")
	o.de(gris, Carpintero.METAL)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.3, 0.3]:
			o.caja(Vector3(s * w - 0.05, 0, z - 0.04), Vector3(s * w + 0.05, 0.43, z + 0.04))
	for z: float in [-0.31, 0.31]:
		o.caja(Vector3(-w, 0, z - 0.015), Vector3(w, 0.07, z + 0.015))
		o.caja(Vector3(-w, 0.37, z - 0.015), Vector3(w, 0.43, z + 0.015))
	# la tapa, media caña con sus flejes
	o.t = Transform3D(Basis(Vector3.RIGHT, -1.75 if abierto else 0.0), Vector3(0, 0.43, -0.3))
	for i in 7:
		var a := i * PI / 7
		var b := (i + 1) * PI / 7
		var p := Vector2(cos(a) * 0.3, sin(a) * 0.27)
		var q := Vector2(cos(b) * 0.3, sin(b) * 0.27)
		for f: Array in [[-w, w, 1.0, TABLA.darkened(0.08 * (i % 2)), Carpintero.MADERA], [-w - 0.03, -w + 0.07, 1.08, gris, Carpintero.METAL], [w - 0.07, w + 0.03, 1.08, gris, Carpintero.METAL], [-0.05, 0.05, 1.08, gris, Carpintero.METAL]]:
			var k: float = f[2]
			var x0: float = f[0]
			var x1: float = f[1]
			var z := 0.3
			o.de(f[3], f[4]).cara(Vector3(x0, p.y * k, z + p.x * k), Vector3(x1, p.y * k, z + p.x * k), Vector3(x1, q.y * k, z + q.x * k), Vector3(x0, q.y * k, z + q.x * k), [], f[4] == Carpintero.MADERA)
			o.cara(Vector3(x1, 0, z), Vector3(x1, 0, z), Vector3(x1, q.y * k, z + q.x * k), Vector3(x1, p.y * k, z + p.x * k), [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], false)
			o.cara(Vector3(x0, 0, z), Vector3(x0, 0, z), Vector3(x0, p.y * k, z + p.x * k), Vector3(x0, q.y * k, z + q.x * k), [Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT], false)
	o.de(Color("4a2f1e"), Carpintero.MADERA).cara(Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(w, 0, 0.6), Vector3(-w, 0, 0.6))
	o.de(ORO if abierto else gris.lightened(0.15), Carpintero.METAL).caja(Vector3(-0.08, -0.1, 0.61), Vector3(0.08, 0.08, 0.66))
	o.t = Transform3D.IDENTITY


static func _llama(o: Carpintero, donde: Vector3, r: float, h: float) -> void:
	o.t = Transform3D(Basis(), donde)
	for f: Array in [[Color("f0531c"), 1.0, 0.0], [Color("ff9a2b"), 0.74, 0.02], [Color("ffe07a"), 0.45, 0.04]]:
		var k: float = f[1]
		for i in 3: # tres lenguas que se cruzan; las de dentro asoman por delante
			var g: float = i * TAU / 6 + 0.3
			var p := PackedVector2Array([Vector2(-0.35, 0), Vector2(0.35, 0), Vector2(0.9, 0.28), Vector2(0.55, 0.5), Vector2(0.62, 0.68), Vector2(0.2, 0.72), Vector2(0.05, 1.0), Vector2(-0.3, 0.7), Vector2(-0.6, 0.6), Vector2(-0.95, 0.3)])
			for j in p.size():
				p[j] *= Vector2(r * k, h * k)
			var grueso: float = 0.02 + r * (1.0 - k) * 0.6
			o.t = Transform3D(Basis(Vector3.UP, g), donde)
			o.de(f[0], Carpintero.LLAMA).recorte(p, -grueso, grueso)
	o.t = Transform3D.IDENTITY


## Antorcha en su pie de hierro: vale igual contra una pared que en medio de una sala.
static func _antorcha(o: Carpintero) -> void:
	o.de(HIERRO, Carpintero.METAL)
	for i in 3:
		var g := i * TAU / 3 + 0.5
		o.viga(Vector3(0, 0.42, 0), Vector3(sin(g) * 0.24, 0, cos(g) * 0.24), 0.045, 0.045)
	o.torno([[0.035, 0.34], [0.035, 0.8], [0.07, 0.83], [0.07, 0.88], [0.04, 0.9]], 8)
	o.de(TABLON, Carpintero.MADERA).torno([[0.05, 0.86], [0.055, 1.02]], 8)
	o.de(HIERRO, Carpintero.METAL).torno([[0.05, 1.0], [0.12, 1.06], [0.15, 1.16], [0.12, 1.17], [0.0, 1.13]], 8)
	_llama(o, Vector3(0, 1.12, 0), 0.15, 0.46)


static func _verja(o: Carpintero) -> void:
	var w := 1.1
	for s: float in [-1.0, 1.0]:
		for i in 7:
			var x := s * 1.24
			o.de(PIEDRA.darkened(0.08 * (i % 2)), Carpintero.PIEDRA).caja(Vector3(x - 0.15 - 0.02 * (i % 2), i * 0.37, -0.17), Vector3(x + 0.15 + 0.02 * (i % 2), i * 0.37 + 0.365, 0.17))
	o.de(HIERRO.darkened(0.1), Carpintero.METAL)
	for i in 7:
		var x := lerpf(-w * 0.86, w * 0.86, i / 6.0)
		var y := 2.5 + 0.5 * sqrt(maxf(0.0, 1.0 - pow(x / w, 2)))
		o.viga(Vector3(x, 0, 0), Vector3(x, y, 0), 0.055, 0.055)
		o.viga(Vector3(x, y, 0), Vector3(x, y + 0.08, 0), 0.05, 0.05, 2.2)
		o.viga(Vector3(x, y + 0.08, 0), Vector3(x, y + 0.27, 0), 0.11, 0.07, 0.05)
	for y: float in [0.3, 1.1, 1.95]:
		o.caja(Vector3(-w, y, -0.04), Vector3(w, y + 0.08, 0.04))
	for i in 10: # el arco
		var a := i * PI / 10
		var b := (i + 1) * PI / 10
		o.viga(Vector3(cos(a) * w, 2.3 + sin(a) * 0.55, 0), Vector3(cos(b) * w, 2.3 + sin(b) * 0.55, 0), 0.08, 0.08)
	for s: float in [-1.0, 1.0]:
		o.viga(Vector3(s * w, 0, 0), Vector3(s * w, 2.35, 0), 0.07, 0.07)
	o.de(HIERRO.lightened(0.12), Carpintero.METAL).caja(Vector3(0.62, 1.0, -0.09), Vector3(1.0, 1.32, 0.09))


static func _rocas(o: Carpintero) -> void:
	o.de(PIEDRA.darkened(0.08), Carpintero.PIEDRA)
	o.pedrusco(Vector3(-0.08, -0.05, -0.12), Vector3(0.52, 1.12, 0.46), 11)
	o.pedrusco(Vector3(-0.58, -0.05, 0.05), Vector3(0.33, 0.55, 0.34), 4)
	o.pedrusco(Vector3(0.5, -0.05, 0.06), Vector3(0.42, 0.7, 0.38), 7)
	o.pedrusco(Vector3(0.1, -0.05, 0.42), Vector3(0.27, 0.36, 0.24), 23)


## Muñeco de práctica: poste, cuerpo de paja atado con cuerda, brazos de palo y cabeza de saco.
static func _muneco(o: Carpintero) -> void:
	var paja := Color("c9a659")
	var cuerda := Color("6e4a2a")
	o.de(TABLON, Carpintero.MADERA)
	o.viga(Vector3(-0.42, 0.06, 0), Vector3(0.42, 0.06, 0), 0.12, 0.12)
	o.viga(Vector3(0, 0.06, -0.42), Vector3(0, 0.06, 0.42), 0.12, 0.12)
	o.tubo(Vector3(0, 0, 0), Vector3(0, 1.5, 0), 0.07, 0.06)
	o.tubo(Vector3(-0.68, 1.2, 0), Vector3(0.68, 1.2, 0), 0.055, 0.055)
	o.de(paja, Carpintero.TELA).torno([[0.0, 0.52], [0.24, 0.52], [0.27, 0.62], [0.2, 0.84], [0.28, 1.12], [0.25, 1.3], [0.08, 1.4], [0.0, 1.4]], 12, 0.8)
	for s: float in [-1.0, 1.0]:
		o.tubo(Vector3(s * 0.2, 1.2, 0), Vector3(s * 0.52, 1.2, 0), 0.1, 0.12)
	o.bola(Vector3(0, 1.62, 0), Vector3(0.19, 0.22, 0.19), 12)
	o.de(cuerda, Carpintero.TELA).torno([[0.21, 0.81], [0.225, 0.83], [0.225, 0.87], [0.21, 0.89]], 12, 0.8)
	o.torno([[0.09, 1.4], [0.13, 1.41], [0.13, 1.46], [0.09, 1.47]], 12)
	for s: float in [-1.0, 1.0]:
		o.tubo(Vector3(s * 0.45, 1.2, 0), Vector3(s * 0.49, 1.2, 0), 0.125, 0.125)
		o.viga(Vector3(s * 0.08 - 0.03, 1.62, 0.18), Vector3(s * 0.08 + 0.03, 1.7, 0.18), 0.02, 0.03) # ojos en aspa
		o.viga(Vector3(s * 0.08 + 0.03, 1.62, 0.18), Vector3(s * 0.08 - 0.03, 1.7, 0.18), 0.02, 0.03)
	o.de(Color("b0303a"), Carpintero.TELA).torno([[0.0, 0.0], [0.13, 0.0], [0.13, 0.02], [0.0, 0.02]], 12) # tapa del pie
	o.viga(Vector3(0, 1.0, 0.2), Vector3(0, 1.14, 0.23), 0.14, 0.03) # la diana


static func _hoguera(o: Carpintero) -> void:
	for i in 10:
		var g := i * TAU / 10
		o.de(PIEDRA.darkened(0.07 * (i % 3)), Carpintero.PIEDRA).pedrusco(Vector3(sin(g) * 0.42, -0.02, cos(g) * 0.42), Vector3(0.13, 0.15, 0.12), i + 1)
	for i in 5:
		var g := i * TAU / 5 + 0.3
		o.de(TABLON.darkened(0.15), Carpintero.MADERA).viga(Vector3(sin(g) * 0.32, 0.05, cos(g) * 0.32), Vector3(sin(g) * -0.04, 0.26, cos(g) * -0.04), 0.09, 0.09)
	_llama(o, Vector3(0, 0.12, 0), 0.24, 0.72)


# ---- Los restos del pantano, según la lámina de Edu --------------------------------------------------------------

## Una tira de tabla que se ve por las dos caras.
static func _tira(o: Carpintero, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	o.cara(a, b, c, d)
	o.cara(b, a, d, c)


## La popa, plana, al oeste; la proa, en punta, al este.
static func _barca(o: Carpintero) -> void:
	var corte := func(t: float) -> Array: # medio ancho y altura del borde, del fondo a la regala
		var k := 1.0 - pow(maxf(t, 0.0), 2.6)
		var ancho := (0.62 - 0.12 * minf(t, 0.0) * minf(t, 0.0)) * maxf(k, 0.03)
		var alza := 0.16 * t * t
		return [Vector3(t * 1.35, alza, ancho * 0.5), Vector3(t * 1.5, 0.24 + alza, ancho * 0.82), Vector3(t * 1.6, 0.46 + alza, ancho * 0.97), Vector3(t * 1.68, 0.68 + alza * 1.7, ancho * 1.05)]
	var n := 9
	for i in n:
		var p: Array = corte.call(-1.0 + 2.0 * i / n)
		var q: Array = corte.call(-1.0 + 2.0 * (i + 1) / n)
		for s: float in [-1.0, 1.0]:
			var e := Vector3(1, 1, s)
			for f in 3:
				o.de([MUSGO.lerp(MOJADA, 0.45), MOJADA.darkened(0.12), MOJADA.lightened(0.08)][f], Carpintero.MADERA)
				_tira(o, p[f] * e, q[f] * e, q[f + 1] * e, p[f + 1] * e)
			o.de(TABLON, Carpintero.MADERA).viga(p[3] * e, q[3] * e, 0.09, 0.08)
		o.de(MOJADA.darkened(0.35), Carpintero.MADERA)
		_tira(o, p[0], q[0], q[0] * Vector3(1, 1, -1), p[0] * Vector3(1, 1, -1))
	var popa: Array = corte.call(-1.0)
	for f in 3:
		o.de(MOJADA.darkened(0.1 * f), Carpintero.MADERA)
		_tira(o, popa[f], popa[f + 1], popa[f + 1] * Vector3(1, 1, -1), popa[f] * Vector3(1, 1, -1))
	for t: float in [-0.62, -0.05, 0.48]:
		var c: Array = corte.call(t)
		o.de(TABLA.darkened(0.25), Carpintero.MADERA).caja(Vector3(t * 1.6 - 0.14, c[2].y + 0.02, -c[2].z), Vector3(t * 1.6 + 0.14, c[2].y + 0.08, c[2].z))
	o.de(MOJADA.darkened(0.2), Carpintero.MADERA).viga(Vector3(1.36, 0.14, 0), Vector3(1.72, 1.06, 0), 0.1, 0.12)
	o.de(HIERRO, Carpintero.METAL).viga(Vector3(0.3, 0.68, 0.62), Vector3(0.3, 0.86, 0.66), 0.05, 0.05)


static func _vuelta_de_soga(o: Carpintero, y: float, radio: float) -> void:
	o.de(SOGA, Carpintero.MADERA).torno([[radio, y - 0.04], [radio + 0.05, y - 0.01], [radio + 0.05, y + 0.03], [radio, y + 0.06]], 10)


static func _amarre(o: Carpintero) -> void:
	o.de(MOJADA.darkened(0.3), Carpintero.MADERA).torno([[0.2, -1.2], [0.24, 0.0], [0.23, 0.35]], 9)
	o.de(MOJADA, Carpintero.MADERA).torno([[0.23, 0.35], [0.22, 1.4], [0.24, 1.42], [0.22, 1.5]], 9)
	o.de(TABLA, Carpintero.MADERA).torno([[0.22, 1.5], [0.0, 1.52]], 9)
	for y: float in [0.92, 1.02, 1.12, 0.74]:
		_vuelta_de_soga(o, y, 0.225)
	o.tubo(Vector3(0.24, 0.76, 0.1), Vector3(0.46, 0.5, 0.2), 0.03, 0.03, 6)
	o.tubo(Vector3(0.46, 0.5, 0.2), Vector3(0.8, 0.4, 0.22), 0.03, 0.02, 6)
	o.tubo(Vector3(-0.22, 0.9, 0.08), Vector3(-0.44, 0.3, 0.22), 0.03, 0.02, 6)


static func _tronco_hueco(o: Carpintero) -> void:
	var corteza := Color("5f4733")
	o.de(corteza, Carpintero.MADERA).torno([[0.62, -0.2], [0.52, 0.1], [0.42, 0.5], [0.38, 1.0], [0.39, 1.4]], 11)
	o.de(Color("1d1511"), Carpintero.MADERA).torno([[0.3, 1.38], [0.0, 1.36]], 11)
	for i in 11: # el borde roto, astilla a astilla
		var g := i * TAU / 11
		var alto := 1.55 + 0.6 * absf(sin(i * 2.3 + 0.7)) * (1.0 if i % 3 else 0.45)
		var r := Vector3(sin(g), 0, cos(g))
		o.de(corteza.darkened(0.12 * (i % 3)), Carpintero.MADERA).t = Transform3D(Basis(Vector3.UP, g), Vector3.ZERO)
		o.viga(Vector3(0, 1.2, 0.35), Vector3(0, alto, 0.38), 0.24, 0.09, 0.3)
		o.t = Transform3D.IDENTITY
		if i % 2 == 0:
			o.de(corteza.darkened(0.15), Carpintero.MADERA).tubo(r * 0.4 + Vector3.UP * 0.42, r * 0.78 + Vector3.UP * 0.12, 0.17, 0.11, 7)
			o.tubo(r * 0.76 + Vector3.UP * 0.13, r.rotated(Vector3.UP, 0.25) * 1.15 + Vector3.DOWN * 0.06, 0.11, 0.04, 6)
			o.de(MUSGO, Carpintero.TELA).bola(r * 0.5 + Vector3.UP * 0.44, Vector3(0.17, 0.12, 0.17), 7)
	o.de(corteza, Carpintero.MADERA).tubo(Vector3(0.3, 1.0, 0), Vector3(0.66, 1.36, 0.05), 0.08, 0.05, 6)
	o.tubo(Vector3(0.66, 1.36, 0.05), Vector3(0.72, 1.72, 0.05), 0.05, 0.015, 6)
	o.tubo(Vector3(0.66, 1.36, 0.05), Vector3(0.9, 1.45, 0.12), 0.04, 0.012, 6)
	for y: float in [0.72, 0.92]: # hongos de repisa
		o.t = Transform3D(Basis(), Vector3(-0.38, y, 0.12))
		o.de(Color("c98f62"), Carpintero.MADERA).torno([[0.0, -0.05], [0.2, 0.0], [0.17, 0.05], [0.0, 0.08]], 9)
	o.t = Transform3D.IDENTITY


## El mismo sitio para la luz que el farol de hierro.
static func _farol_pantano(o: Carpintero) -> void:
	o.de(MOJADA, Carpintero.MADERA)
	var palo := [Vector3(0, -0.2, 0), Vector3(0.05, 0.9, 0.02), Vector3(-0.04, 1.7, 0), Vector3(0.0, 2.3, -0.02), Vector3(-0.1, 3.1, 0)]
	for i in 4:
		o.tubo(palo[i], palo[i + 1], 0.15 - i * 0.015, 0.135 - i * 0.015, 8)
	o.tubo(Vector3(-0.28, 2.8, 0), Vector3(0.4, 2.92, 0), 0.075, 0.065, 7)
	o.tubo(Vector3(0.4, 2.92, 0), Vector3(0.84, 3.14, 0), 0.065, 0.05, 7)
	o.tubo(Vector3(0.0, 2.2, 0), Vector3(0.32, 2.88, 0), 0.045, 0.04, 6)
	_vuelta_de_soga(o, 2.82, 0.12)
	o.t = Transform3D(Basis(), Vector3(-0.08, 0, 0))
	_vuelta_de_soga(o, 2.92, 0.12)
	o.t = Transform3D(Basis(), Vector3(0.62, 0, 0))
	o.de(HIERRO, Carpintero.METAL).viga(Vector3(0, 3.02, 0), Vector3(0, 2.6, 0), 0.035, 0.035)
	o.de(Color("8a4a2c"), Carpintero.METAL).torno([[0.0, 2.36], [0.27, 2.36], [0.22, 2.44], [0.08, 2.6], [0.0, 2.66]], 6)
	o.torno([[0.0, 1.96], [0.17, 1.98], [0.2, 2.05], [0.0, 2.06]], 6)
	for i in 6:
		var g := i * TAU / 6
		o.viga(Vector3(sin(g) * 0.17, 2.04, cos(g) * 0.17), Vector3(sin(g) * 0.2, 2.38, cos(g) * 0.2), 0.03, 0.03)
	o.de(Color("ffcf6e"), Carpintero.CRISTAL).torno([[0.145, 2.06], [0.175, 2.36]], 6)
	o.t = Transform3D.IDENTITY


## Choza sobre pilotes. El piso queda a 1,3 m del pie.
static func _palafito(o: Carpintero) -> void:
	o.de(MOJADA.darkened(0.25), Carpintero.MADERA)
	for x: float in [-1.75, 0.0, 1.75]:
		for z: float in [-1.5, 0.2, 1.6]:
			o.tubo(Vector3(x, -1.6, z), Vector3(x * 0.97, 1.25, z), 0.12, 0.1, 7)
	for z: float in [-1.5, 1.6]:
		o.viga(Vector3(-1.75, 0.3, z), Vector3(0, 1.1, z), 0.09, 0.07)
		o.viga(Vector3(1.75, 0.3, z), Vector3(0, 1.1, z), 0.09, 0.07)
	for i in 13:
		var x := -1.95 + i * 0.3
		o.de(TABLA.darkened(0.25 + 0.08 * (i % 3)), Carpintero.MADERA).caja(Vector3(x, 1.2, -1.7), Vector3(x + 0.285, 1.3, 1.8 - 0.05 * (i % 2)))
	for i in 11: # paredes de tablas
		var x := -1.5 + i * 0.273
		var tope := 2.75 + 0.95 * (1.0 - absf(x + 0.13) / 1.5)
		o.de(MOJADA.lightened(0.06 * (i % 3)), Carpintero.MADERA)
		for z: float in [-1.4, 0.65]:
			o.caja(Vector3(x, 1.3, z - 0.05), Vector3(x + 0.26, tope, z + 0.05))
	for i in 8:
		var z := -1.42 + i * 0.262
		o.de(MOJADA.lightened(0.06 * (i % 3)), Carpintero.MADERA)
		for x: float in [-1.5, 1.5]:
			if x > 0.0 and i in [3, 4]: # la ventana
				o.caja(Vector3(x - 0.05, 1.3, z), Vector3(x + 0.05, 1.85, z + 0.25))
				o.caja(Vector3(x - 0.05, 2.4, z), Vector3(x + 0.05, 2.8, z + 0.25))
			else:
				o.caja(Vector3(x - 0.05, 1.3, z), Vector3(x + 0.05, 2.8, z + 0.25))
	o.de(Color("17120f"), Carpintero.MADERA).caja(Vector3(1.4, 1.8, -0.7), Vector3(1.47, 2.45, 0.0))
	o.de(TABLON.darkened(0.3), Carpintero.MADERA).caja(Vector3(-0.42, 1.3, 0.68), Vector3(0.34, 2.55, 0.74)) # la puerta
	o.de(TABLA.darkened(0.2), Carpintero.MADERA).caja(Vector3(-0.56, 2.55, 0.68), Vector3(0.48, 2.7, 0.8))
	for x: float in [-0.52, 0.36]:
		o.caja(Vector3(x, 1.3, 0.68), Vector3(x + 0.1, 2.6, 0.79))
	var paja := Color("a08a4e")
	for s: float in [-1.0, 1.0]: # tejado de paja, a capas
		for f in 4:
			var a := Vector3(s * (0.05 + f * 0.48), 3.98 - f * 0.4, 0)
			var b := Vector3(s * (0.68 + f * 0.48), 3.5 - f * 0.4, 0)
			o.de(paja.darkened(0.07 * f + (0.05 if s < 0.0 else 0.0)), Carpintero.MADERA)
			o.viga(a + Vector3(0, 0, -0.35), b + Vector3(0, 0, -0.35), 0.14, 2.9 - 0.08 * (f % 2))
		for z: float in [-1.5, -0.3, 0.95]:
			o.de(TABLON.darkened(0.15), Carpintero.MADERA).tubo(Vector3(-s * 0.28, 4.35, z), Vector3(s * 2.0, 2.52, z), 0.06, 0.05, 6)
	o.tubo(Vector3(0, 4.08, -1.9), Vector3(0, 4.08, 1.25), 0.08, 0.08, 6)
	o.de(TABLON, Carpintero.MADERA)
	for x: float in [-1.85, -0.95, 0.95, 1.85]:
		o.tubo(Vector3(x, 1.25, 1.65), Vector3(x, 2.1, 1.65), 0.06, 0.05, 6)
	for s: float in [-1.0, 1.0]:
		o.tubo(Vector3(s * 1.95, 1.95, 1.65), Vector3(s * 0.85, 1.98, 1.65), 0.045, 0.045, 6)
	for s: float in [-0.35, 0.35]: # la escala, hasta el agua
		o.tubo(Vector3(s, 1.35, 1.78), Vector3(s, -0.3, 2.45), 0.055, 0.055, 6)
	for i in 5:
		o.tubo(Vector3(-0.42, 1.1 - i * 0.3, 1.9 + i * 0.12), Vector3(0.42, 1.1 - i * 0.3, 1.9 + i * 0.12), 0.04, 0.04, 6)
