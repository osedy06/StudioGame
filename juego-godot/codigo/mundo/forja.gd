class_name Forja
extends StaticBody3D
## La herrería de Bruno: solera de piedra, fogón con campana y chimenea, fuelle, yunque en su tocón, pila de templar,
## piedra de afilar y lo que ha ido forjando. Abierta por delante: el tejado de una sola agua deja ver el interior.
## El punto del nodo es el centro del taller; Bruno trabaja en PUESTO, detrás del yunque.

const PUESTO := Vector2(0.7, -0.68)       ## dónde se pone Bruno, desde el centro
const YUNQUE := Vector3(0.7, 0.92, 0.1)  ## donde cae el martillo
const FUEGO := Vector3(-2.3, 1.1, -1.95)
const ROJO := Color("ff7a24")

var _luz := OmniLight3D.new()
var _brasas: StandardMaterial3D
var _t := 0.0


func en(p: Vector3) -> Forja:
	position = p
	return self


func _ready() -> void:
	collision_layer = Capas.SOLIDO
	collision_mask = 0
	_obra()
	_tejado()
	var o := Carpintero.new()
	_armazon(o)
	_fuelle(o)
	_yunque(o)
	_pila(o)
	_afilar(o)
	_colgado(o)
	_armero(o)
	_suelto(o)
	_cartel(o)
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/mueble.gdshader")
	_malla(o.terminar(m))
	_fogon()
	_luz.light_color = Color(1, 0.5, 0.2)
	_luz.omni_range = 7.5
	_luz.light_specular = 0.0
	_luz.position = FUEGO + Vector3(0.2, 0.7, 1.0)
	add_child(_luz)
	for c: Array in [[Vector3(-2.3, 1.3, -2.25), Vector3(2.6, 2.6, 1.5)], [Vector3(0.7, 0.6, 0.1), Vector3(1.1, 1.2, 0.5)], [Vector3(2.9, 0.5, -0.95), Vector3(1.5, 1.0, 0.8)],
			[Vector3(-3.3, 0.6, 0.0), Vector3(0.8, 1.2, 0.9)], [Vector3(0, 1.2, -3.1), Vector3(8.6, 2.4, 0.3)], [Vector3(2.7, 0.6, -2.65), Vector3(2.2, 1.2, 0.6)], [Vector3(-0.35, 0.4, -2.5), Vector3(0.9, 0.8, 0.9)]]:
		_choque(c[0], c[1])
	for x: float in [-4.05, 4.05]:
		for z: float in [-2.85, 0.95]:
			_choque(Vector3(x, 1.5, z), Vector3(0.3, 3, 0.3))


func _malla(m: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)


## Lo que es de piedra de sillería: pared, fogón y chimenea.
func _obra() -> void:
	var tp := Vector2(2.818, 1.523)
	var tb := Vector2(2.818, 0.4318)
	var m := Malla.new()
	m.caja(Vector3(-4.3, 0, -3.25), Vector3(4.3, 2.3, -2.98), tp)
	m.caja(Vector3(-3.5, 0, -2.98), Vector3(-1.1, 0.95, -1.5), tp)
	for x: float in [-3.5, -1.42]:
		m.caja(Vector3(x, 1.07, -2.98), Vector3(x + 0.32, 1.95, -1.6), tp)
	m.caja(Vector3(-2.75, 3.0, -2.95), Vector3(-1.85, 5.7, -2.15), tp)
	# la campana se estrecha hasta la chimenea
	var a := [Vector3(-3.55, 2.2, -1.5), Vector3(-1.05, 2.2, -1.5), Vector3(-1.05, 2.2, -2.98), Vector3(-3.55, 2.2, -2.98)]
	var b := [Vector3(-2.75, 3.3, -2.15), Vector3(-1.85, 3.3, -2.15), Vector3(-1.85, 3.3, -2.95), Vector3(-2.75, 3.3, -2.95)]
	for i in 3:
		m.cara(a[i], a[i + 1], b[i + 1], b[i], 0, 0.9, a[i].distance_to(a[i + 1]) / tp.x, 0)
	m.cara(b[3] + Vector3(-0.0, 0, 0), a[3], a[0], b[0], 0, 0, 0.5, 0.9)
	var malla := m.terminar(load("res://materiales/muro.tres"))
	m = Malla.new()
	m.caja(Vector3(-4.4, 2.3, -3.33), Vector3(4.4, 2.44, -2.9), tb)
	m.caja(Vector3(-3.62, 0.95, -2.98), Vector3(-0.98, 1.07, -1.38), tb)
	m.caja(Vector3(-3.62, 1.95, -2.98), Vector3(-0.98, 2.2, -1.42), tb)
	m.caja(Vector3(-2.87, 5.7, -3.07), Vector3(-1.73, 5.88, -2.03), tb)
	m.terminar(load("res://materiales/borde.tres"), malla)
	_malla(malla)


func _tejado() -> void:
	var t := ShaderMaterial.new()
	t.shader = load("res://sombreadores/superficie.gdshader")
	t.set_shader_parameter(&"dibujo", load("res://arte/casas/pizarra.png"))
	t.set_shader_parameter(&"relieve", load("res://arte/casas/pizarra_relieve.png"))
	var m := Malla.new()
	# faldón en dos trozos, que dejan pasar la chimenea, y su cara de abajo
	var alto := func(z: float) -> float: return lerpf(3.2, 4.4, (-0.95 - z) / 2.6)
	for f: Array in [[-4.75, 4.75, -0.95, -2.12], [-4.75, -2.75, -2.12, -3.55], [-1.85, 4.75, -2.12, -3.55]]:
		var y0: float = alto.call(f[2])
		var y1: float = alto.call(f[3])
		m.cara(Vector3(f[0], y0, f[2]), Vector3(f[1], y0, f[2]), Vector3(f[1], y1, f[3]), Vector3(f[0], y1, f[3]), f[0] / 1.5, -f[2] / 1.4, f[1] / 1.5, -f[3] / 1.4)
		m.cara(Vector3(f[1], y0 - 0.1, f[2]), Vector3(f[0], y0 - 0.1, f[2]), Vector3(f[0], y1 - 0.1, f[3]), Vector3(f[1], y1 - 0.1, f[3]), 0, 1, 2, 0)
	_malla(m.terminar(t))


func _armazon(o: Carpintero) -> void:
	var viejo := Muebles.TABLON
	for x: float in [-4.05, 4.05]:
		o.de(viejo, Carpintero.MADERA).viga(Vector3(x, 0.2, 0.95), Vector3(x, 3.0, 0.95), 0.24, 0.24)
		o.viga(Vector3(x, 0.2, -2.8), Vector3(x, 3.95, -2.8), 0.24, 0.24)
		o.viga(Vector3(x, 3.02, 1.15), Vector3(x, 3.0, -1.0), 0.16, 0.18)
		o.viga(Vector3(x, 2.98, -0.98), Vector3(x, 4.08, -3.4), 0.16, 0.16)     # sostiene el faldón
		o.viga(Vector3(x, 2.2, 0.95), Vector3(x - signf(x) * 0.75, 2.92, 0.95), 0.12, 0.12)
		o.de(Muebles.PIEDRA, Carpintero.PIEDRA).caja(Vector3(x - 0.2, 0, 0.75), Vector3(x + 0.2, 0.22, 1.15))
		o.caja(Vector3(x - 0.2, 0, -3.0), Vector3(x + 0.2, 0.22, -2.6))
	o.de(viejo.lightened(0.05), Carpintero.MADERA).viga(Vector3(-4.35, 3.0, 0.95), Vector3(4.35, 3.0, 0.95), 0.2, 0.22)
	o.viga(Vector3(-4.7, 3.12, -1.0), Vector3(4.7, 3.12, -1.0), 0.12, 0.14)
	for x: float in [-0.6, 1.2, 2.8]:
		o.viga(Vector3(x, 3.08, 1.1), Vector3(x, 3.13, -1.0), 0.1, 0.12)
	# herraduras y un candil en la viga
	for x: float in [1.65, 2.0]:
		_herradura(o, Transform3D(Basis(), Vector3(x, 2.68, 1.07)))
	o.de(Muebles.HIERRO, Carpintero.METAL).viga(Vector3(-0.35, 2.9, 0.95), Vector3(-0.35, 2.62, 0.95), 0.025, 0.025)
	o.t = Transform3D(Basis(), Vector3(-0.35, 2.3, 0.95))
	o.torno([[0.0, 0.0], [0.12, 0.0], [0.12, 0.04], [0.09, 0.05]], 8)
	o.torno([[0.12, 0.24], [0.04, 0.33], [0.0, 0.34]], 8)
	o.de(Color("ffcf6e"), Carpintero.CRISTAL).torno([[0.085, 0.05], [0.1, 0.24]], 8)
	o.t = Transform3D.IDENTITY


func _herradura(o: Carpintero, donde: Transform3D) -> void:
	o.t = donde
	o.de(Muebles.HIERRO.lightened(0.1), Carpintero.METAL)
	for i in 7:
		var a := lerpf(-0.75, 3.9, i / 7.0)
		var b := lerpf(-0.75, 3.9, (i + 1) / 7.0)
		o.viga(Vector3(cos(a) * 0.12, sin(a) * -0.15, 0), Vector3(cos(b) * 0.12, sin(b) * -0.15, 0), 0.045, 0.03)
	o.t = Transform3D.IDENTITY


## El fuelle, a la derecha del fogón, con la boca metida en las brasas.
func _fuelle(o: Carpintero) -> void:
	o.t = Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.45, 1.0, -1.55))
	for y: float in [0.0, 0.34]:
		o.de(Muebles.TABLA.darkened(y * 0.3), Carpintero.MADERA)
		o.t = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, 0.18 * (y - 0.17) / 0.17), Vector3(-0.5, 0.95 + y * 0.5, -1.75))
		o.viga(Vector3(-0.35, y * 0.2, 0), Vector3(0.75, y * 0.55, 0), 0.05, 0.5)
	o.t = Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.5, 0.95, -1.75))
	for i in 4:
		o.de(Color("6b3f2a").darkened(0.12 * (i % 2)), Carpintero.TELA).viga(Vector3(-0.3 + i * 0.24, 0.02, 0), Vector3(-0.3 + i * 0.24, 0.1 + i * 0.085, 0), 0.22, 0.4)
	o.de(Muebles.HIERRO, Carpintero.METAL).tubo(Vector3(-0.35, 0.08, 0), Vector3(-0.95, 0.12, 0), 0.06, 0.035)
	o.de(Muebles.TABLON, Carpintero.MADERA)
	for x: float in [-0.25, 0.65]:
		o.viga(Vector3(x, -0.95, -0.18), Vector3(x, 0.0, -0.18), 0.09, 0.09)
		o.viga(Vector3(x, -0.95, 0.18), Vector3(x, 0.0, 0.18), 0.09, 0.09)
	o.t = Transform3D.IDENTITY


func _yunque(o: Carpintero) -> void:
	o.t = Transform3D(Basis(), Vector3(YUNQUE.x, 0, YUNQUE.z))
	o.de(Muebles.TABLON, Carpintero.MADERA).torno([[0.36, 0.0], [0.31, 0.12], [0.3, 0.5], [0.0, 0.5]], 11)
	o.de(Muebles.HIERRO, Carpintero.METAL).torno([[0.315, 0.36], [0.315, 0.43]], 11)
	var c := Muebles.HIERRO.lightened(0.12)
	o.de(c, Carpintero.METAL).viga(Vector3(0, 0.5, 0), Vector3(0, 0.6, 0), 0.5, 0.36, 0.7)
	o.viga(Vector3(0, 0.6, 0), Vector3(0, 0.74, 0), 0.24, 0.2, 1.25)
	o.de(c.lightened(0.12), Carpintero.METAL).caja(Vector3(-0.36, 0.72, -0.14), Vector3(0.34, 0.9, 0.14))
	o.viga(Vector3(0.34, 0.82, 0), Vector3(0.68, 0.85, 0), 0.16, 0.24, 0.15)
	o.viga(Vector3(-0.36, 0.84, 0), Vector3(-0.52, 0.86, 0), 0.1, 0.2, 0.8)
	# la hoja que está forjando, aún al rojo por la punta
	o.de(c, Carpintero.METAL).caja(Vector3(0.12, 0.905, -0.025), Vector3(0.62, 0.93, 0.025))
	o.de(ROJO, Carpintero.CRISTAL).caja(Vector3(-0.3, 0.905, -0.03), Vector3(0.12, 0.932, 0.03))
	o.t = Transform3D.IDENTITY


## Pila de madera con flejes, donde se templa lo que sale del yunque.
func _pila(o: Carpintero) -> void:
	o.t = Transform3D(Basis(), Vector3(2.9, 0, -0.95))
	o.de(Muebles.TABLA, Carpintero.MADERA)
	for z: float in [-0.34, 0.28]:
		o.caja(Vector3(-0.72, 0.08, z), Vector3(0.72, 0.62, z + 0.06))
	for x: float in [-0.72, 0.66]:
		o.caja(Vector3(x, 0.08, -0.28), Vector3(x + 0.06, 0.62, 0.28))
	o.de(Muebles.HIERRO, Carpintero.METAL)
	for x: float in [-0.5, 0.42]:
		o.caja(Vector3(x, 0.0, -0.37), Vector3(x + 0.08, 0.66, -0.34))
		o.caja(Vector3(x, 0.0, 0.34), Vector3(x + 0.08, 0.66, 0.37))
	o.de(Color("3f7f96"), Carpintero.CRISTAL).caja(Vector3(-0.66, 0.1, -0.28), Vector3(0.66, 0.5, 0.28))
	o.de(Muebles.HIERRO.lightened(0.2), Carpintero.METAL).viga(Vector3(0.1, 0.42, 0.05), Vector3(0.42, 1.02, 0.2), 0.05, 0.025) # algo a medio enfriar
	o.t = Transform3D.IDENTITY


func _afilar(o: Carpintero) -> void:
	o.t = Transform3D(Basis(Vector3.UP, 0.35), Vector3(-3.3, 0, 0.0))
	o.de(Muebles.TABLON, Carpintero.MADERA)
	for z: float in [-0.2, 0.2]:
		for x: float in [-0.34, 0.34]:
			o.viga(Vector3(x, 0, z), Vector3(x * 0.4, 0.66, z), 0.08, 0.07)
		o.viga(Vector3(-0.4, 0.62, z), Vector3(0.4, 0.62, z), 0.08, 0.07)
	o.t = o.t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.72, 0))
	o.de(Muebles.PIEDRA.lightened(0.05), Carpintero.PIEDRA).torno([[0.0, -0.08], [0.4, -0.08], [0.42, -0.05], [0.42, 0.05], [0.4, 0.08], [0.0, 0.08]], 16)
	o.de(Muebles.HIERRO, Carpintero.METAL).torno([[0.04, -0.32], [0.04, 0.32]], 6)
	o.viga(Vector3(0, 0.32, 0), Vector3(0.18, 0.32, 0.12), 0.04, 0.04)
	o.viga(Vector3(0.18, 0.32, 0.12), Vector3(0.18, 0.46, 0.12), 0.04, 0.04)
	o.t = Transform3D.IDENTITY


## La tabla de las herramientas, en la pared del fondo.
func _colgado(o: Carpintero) -> void:
	o.t = Transform3D(Basis(), Vector3(0.7, 0, -2.96))
	o.de(Muebles.TABLA.darkened(0.12), Carpintero.MADERA).caja(Vector3(-0.85, 1.72, 0.0), Vector3(0.85, 1.86, 0.06))
	var claro := Muebles.HIERRO.lightened(0.18)
	for i in 2: # martillos
		var x := -0.65 + i * 0.36
		o.de(Muebles.TABLA, Carpintero.MADERA).caja(Vector3(x - 0.02, 1.18, 0.07), Vector3(x + 0.02, 1.78, 0.11))
		o.de(claro, Carpintero.METAL).caja(Vector3(x - 0.13, 1.66 - i * 0.03, 0.04), Vector3(x + 0.13, 1.8, 0.15))
	o.de(claro, Carpintero.METAL) # tenazas
	for s: float in [-1.0, 1.0]:
		o.viga(Vector3(0.12 + s * 0.09, 1.1, 0.09), Vector3(0.12, 1.6, 0.09), 0.03, 0.03)
		o.viga(Vector3(0.12, 1.6, 0.09), Vector3(0.12 + s * 0.05, 1.8, 0.09), 0.035, 0.035)
	_herradura(o, Transform3D(Basis(), Vector3(1.12, 1.66, -2.86)))
	_herradura(o, Transform3D(Basis(), Vector3(1.4, 1.62, -2.86)))


## Espadas y un escudo a la venta.
func _armero(o: Carpintero) -> void:
	o.t = Transform3D(Basis(), Vector3(2.7, 0, -2.6))
	o.de(Muebles.TABLON, Carpintero.MADERA)
	for x: float in [-1.0, 1.0]:
		o.viga(Vector3(x, 0, 0.2), Vector3(x, 1.0, -0.12), 0.09, 0.09)
		o.viga(Vector3(x, 0, -0.2), Vector3(x, 1.0, -0.12), 0.09, 0.09)
	o.viga(Vector3(-1.08, 0.92, -0.05), Vector3(1.08, 0.92, -0.05), 0.1, 0.08)
	o.viga(Vector3(-1.08, 0.12, 0.12), Vector3(1.08, 0.12, 0.12), 0.08, 0.16)
	for i in 4:
		var x := -0.78 + i * 0.34
		var pie := Vector3(x, 0.18, 0.12)
		var alza := Vector3(0.0, 1.0, -0.14).normalized()
		o.de(Color("b9c3d2").darkened(0.08 * (i % 2)), Carpintero.METAL).viga(pie, pie + alza * (0.86 + 0.08 * (i % 2)), 0.075, 0.025)
		var puno := pie + alza * (0.86 + 0.08 * (i % 2))
		o.de(Muebles.ORO if i % 2 else Muebles.HIERRO, Carpintero.METAL).viga(puno + Vector3(-0.13, 0, 0), puno + Vector3(0.13, 0, 0), 0.05, 0.05)
		o.de(Color("5a2f22"), Carpintero.TELA).viga(puno, puno + alza * 0.2, 0.045, 0.045)
	o.t = o.t * Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.2), Vector3(0.72, 0.52, 0.12))
	o.de(Color("8a2632"), Carpintero.MADERA).torno([[0.36, 0.0], [0.36, 0.04], [0.3, 0.07], [0.0, 0.09]], 14)
	o.de(Muebles.HIERRO.lightened(0.15), Carpintero.METAL).torno([[0.39, -0.02], [0.39, 0.05], [0.34, 0.07]], 14)
	o.torno([[0.1, 0.08], [0.08, 0.14], [0.0, 0.16]], 10)
	o.t = Transform3D.IDENTITY


## Carbón junto al fogón y lingotes en una balda.
func _suelto(o: Carpintero) -> void:
	o.t = Transform3D(Basis(), Vector3(-0.35, 0, -2.5))
	o.de(Muebles.TABLA.darkened(0.2), Carpintero.MADERA)
	o.caja(Vector3(-0.42, 0, 0.32), Vector3(0.42, 0.4, 0.38))
	o.caja(Vector3(-0.42, 0, -0.38), Vector3(0.42, 0.4, -0.32))
	for x: float in [-0.42, 0.36]:
		o.caja(Vector3(x, 0, -0.32), Vector3(x + 0.06, 0.4, 0.32))
	for i in 12:
		o.de(Color("26242b").lightened(0.05 * (i % 3)), Carpintero.PIEDRA).pedrusco(Vector3(-0.26 + (i % 4) * 0.17, 0.26 + 0.07 * (i % 2), -0.2 + (i / 4) * 0.2), Vector3(0.13, 0.18, 0.12), i + 40)
	o.t = Transform3D(Basis(Vector3.UP, 0.3), Vector3(-1.75, 0, -0.75))
	o.de(Muebles.TABLA, Carpintero.MADERA).caja(Vector3(-0.42, 0.0, -0.22), Vector3(0.42, 0.09, 0.22))
	for i in 6:
		var x := [-0.26, 0.0, 0.26, -0.13, 0.13, 0.0][i] as float
		var y := [0.09, 0.09, 0.09, 0.19, 0.19, 0.29][i] as float
		o.de(Color("8d97a8").darkened(0.07 * (i % 3)), Carpintero.METAL).viga(Vector3(x, y, 0), Vector3(x, y + 0.1, 0), 0.22, 0.34, 0.78)
	o.t = Transform3D.IDENTITY


## El letrero: un yunque y un martillo, colgado de su brazo en el poste de la izquierda.
func _cartel(o: Carpintero) -> void:
	o.de(Muebles.HIERRO, Carpintero.METAL).viga(Vector3(-4.05, 2.72, 1.0), Vector3(-5.25, 2.72, 1.0), 0.05, 0.05)
	o.viga(Vector3(-4.1, 2.3, 1.0), Vector3(-4.6, 2.7, 1.0), 0.035, 0.035)
	for x: float in [-5.1, -4.5]:
		o.viga(Vector3(x, 2.7, 1.0), Vector3(x, 2.5, 1.0), 0.02, 0.02)
	o.t = Transform3D(Basis(), Vector3(-4.8, 2.06, 1.0))
	o.de(Muebles.TABLA, Carpintero.MADERA).recorte(PackedVector2Array([Vector2(-0.46, -0.36), Vector2(-0.3, -0.46), Vector2(0.3, -0.46), Vector2(0.46, -0.36), Vector2(0.46, 0.44), Vector2(-0.46, 0.44)]), -0.035, 0.035)
	for l: float in [-1.0, 1.0]:
		o.de(Color("2c2a33"), Carpintero.METAL).recorte(PackedVector2Array([Vector2(-0.18, -0.34), Vector2(0.18, -0.34), Vector2(0.08, -0.22), Vector2(0.1, -0.12), Vector2(0.34, -0.02), Vector2(0.34, 0.04), Vector2(-0.24, 0.04), Vector2(-0.24, -0.08), Vector2(-0.08, -0.14), Vector2(-0.08, -0.22)]), l * 0.045 - 0.01, l * 0.045 + 0.01)
		o.de(Muebles.ORO, Carpintero.METAL).viga(Vector3(-0.2, 0.12, l * 0.045), Vector3(0.12, 0.3, l * 0.045), 0.05, 0.02)
		o.viga(Vector3(0.05, 0.37, l * 0.045), Vector3(0.17, 0.17, l * 0.045), 0.13, 0.02)
	o.t = Transform3D.IDENTITY


## Las brasas: carbones oscuros sobre un lecho encendido que respira.
func _fogon() -> void:
	var lecho := MeshInstance3D.new()
	var c := BoxMesh.new()
	c.size = Vector3(1.72, 0.1, 1.25)
	_brasas = StandardMaterial3D.new()
	_brasas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_brasas.albedo_color = Color(2.0, 0.55, 0.12)
	c.material = _brasas
	lecho.mesh = c
	lecho.position = FUEGO + Vector3(0, 0, -0.1)
	add_child(lecho)
	var o := Carpintero.new()
	for i in 40:
		var p := FUEGO + Vector3(-0.76 + (i % 8) * 0.215 + 0.06 * sin(i * 5.1), 0.0, -0.6 + (i / 8) * 0.24 + 0.07 * sin(i * 3.7))
		if sin(i * 7.3) > 0.45: # por estos huecos asoma el fuego
			continue
		o.de(Color("3a2422") if i % 3 else Color("7a2a18"), Carpintero.PIEDRA).pedrusco(p, Vector3(0.12, 0.1 + 0.03 * (i % 3), 0.11), i + 5)
	Muebles._llama(o, FUEGO + Vector3(-0.3, 0.05, -0.3), 0.2, 0.5)
	Muebles._llama(o, FUEGO + Vector3(0.28, 0.05, -0.4), 0.24, 0.62)
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/mueble.gdshader")
	_malla(o.terminar(m))


func _choque(centro: Vector3, tam: Vector3) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	f.position = centro
	add_child(f)


func _process(delta: float) -> void:
	_t += delta
	var k := 0.5 * sin(_t * 9.0) + 0.3 * sin(_t * 23.0)
	_luz.light_energy = 2.4 + k
	_brasas.albedo_color = Color(2.0, 0.55, 0.12) * (1.0 + 0.18 * sin(_t * 1.6) + 0.06 * k)
	if fmod(_t, 0.7) < delta:
		Efectos.chispas(global_position + FUEGO + Vector3(0, 0.3, 0.2), 2, Color(1, 0.55, 0.15), 2.0)
