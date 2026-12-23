@tool
class_name EstructuraRompible
extends StaticBody3D
## Muro, arco o pilar hecho de ladrillos sueltos de verdad.
## Al golpearlo saltan los ladrillos alcanzados y, si lo de arriba se queda sin apoyo, se viene abajo.
## El punto del nodo es el centro de la base. Cambia "celdas" en el Inspector para hacerlo más largo o alto.

signal golpeada(ladrillos_restantes: float)

## Ladrillos a lo largo, a lo alto y a lo ancho.
@export var celdas := Vector3i(6, 8, 1): set = _poner_celdas
@export var ladrillo := Vector3(0.6, 0.3, 0.5): set = _poner_ladrillo
## Hueco de puerta o ventana: primera columna, primera fila, columnas y filas que faltan.
@export var hueco := Rect2i(): set = _poner_hueco
## Cuánto le falta ya por arriba, de 0 (entero) a 1 (muy derruido).
@export_range(0.0, 1.0) var derruido := 0.0: set = _poner_derruido
@export var semilla := 1: set = _poner_semilla
## Ladrillos que aguantan en el aire hacia un lado antes de caerse.
@export var voladizo := 3
@export var material: Material: set = _poner_material

const TILE_ANCHO := 2.818
const FILAS_DIBUJO := 5

var vivos := PackedByteArray()
var total := 1
var _malla: MeshInstance3D
var _pendiente := false


func _ready() -> void:
	collision_layer = Capas.ROMPIBLE
	collision_mask = 0
	add_to_group(&"reponibles")
	_malla = MeshInstance3D.new()
	add_child(_malla, false, Node.INTERNAL_MODE_BACK)
	reponer()


## Vuelve a ponerla entera (al empezar de nuevo o, más adelante, al reconstruir la ciudad).
func reponer() -> void:
	if not _malla:
		return
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	vivos.resize((celdas.x + 1) * celdas.y * celdas.z)
	var altura := PackedInt32Array()
	# Perfil roto: baja hacia un extremo y va a saltos, como un muro viejo.
	var cae := azar.randf() < 0.5
	for i in celdas.x + 1:
		var u := i / float(celdas.x)
		var falta := derruido * ((u if cae else 1.0 - u) * 0.75 + azar.randf_range(0.0, 0.45))
		altura.append(maxi(1, roundi(celdas.y * (1.0 - falta))))
	total = 0
	for j in celdas.y:
		for k in celdas.z:
			for i in celdas.x + 1:
				var hay := (j % 2 == 1 or i < celdas.x) and j < altura[i] and not hueco.has_point(Vector2i(i, j))
				vivos[_n(i, j, k)] = 1 if hay else 0
				total += int(hay)
	rehacer()


func _n(i: int, j: int, k: int) -> int:
	return i + (celdas.x + 1) * (j + celdas.y * k)


func _esta(i: int, j: int, k: int) -> bool:
	return i >= 0 and j >= 0 and k >= 0 and i <= celdas.x and j < celdas.y and k < celdas.z and vivos[_n(i, j, k)] == 1


## Caja de un ladrillo en el espacio del muro. Las filas impares van corridas medio ladrillo, como en un muro real.
func caja(i: int, j: int, k: int) -> AABB:
	var largo := celdas.x * ladrillo.x
	var x0 := i * ladrillo.x - (ladrillo.x / 2 if j % 2 == 1 else 0.0)
	var x1 := minf(x0 + ladrillo.x, largo)
	x0 = maxf(x0, 0.0)
	return AABB(Vector3(x0 - largo / 2, j * ladrillo.y, (k - celdas.z / 2.0) * ladrillo.z), Vector3(x1 - x0, ladrillo.y, ladrillo.z))


func rehacer() -> void:
	_pendiente = false
	for d in get_shape_owners():
		remove_shape_owner(d)
	var m := Malla.new()
	var hay := false
	for j in celdas.y:
		for k in celdas.z:
			var tramo := AABB()
			for i in celdas.x + 2:
				if _esta(i, j, k):
					var c := caja(i, j, k)
					ladrillo_en_malla(m, c, j, Vector3.ZERO, _esta(i, j, k + 1), _esta(i, j, k - 1))
					hay = true
					tramo = tramo.merge(c) if tramo.size.x > 0.0 else c
				elif tramo.size.x > 0.0:
					_choque(tramo)
					tramo = AABB()
	_malla.mesh = m.terminar(material) if hay else null


func _choque(c: AABB) -> void:
	var forma := BoxShape3D.new()
	forma.size = c.size
	var dueno := create_shape_owner(self)
	shape_owner_add_shape(dueno, forma)
	shape_owner_set_transform(dueno, Transform3D(Basis.IDENTITY, c.get_center()))


## Dibuja un ladrillo. Las filas coinciden con las hiladas pintadas en la lámina.
static func ladrillo_en_malla(m: Malla, c: AABB, fila: int, resta: Vector3, tapa_z1 := false, tapa_z0 := false) -> void:
	var a := c.position - resta
	var b := c.end - resta
	var v0 := 0.09 + (FILAS_DIBUJO - 1 - fila % FILAS_DIBUJO) / float(FILAS_DIBUJO)
	var v1 := v0 + 1.0 / FILAS_DIBUJO
	var u := (c.position.x + 40.0) / TILE_ANCHO
	var u2 := u + c.size.x / TILE_ANCHO
	var w := (c.position.z + 40.0) / TILE_ANCHO
	var w2 := w + c.size.z / TILE_ANCHO
	if not tapa_z1:
		m.cara(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), u, v1, u2, v0)
	if not tapa_z0:
		m.cara(Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), u, v1, u2, v0)
	m.cara(Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), w, v1, w2, v0)
	m.cara(Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), w, v1, w2, v0)
	var claro := Color(1.18, 1.16, 1.12)
	m.cara(Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), u, v0 + 0.17, u2, v0 + 0.03, claro)
	m.cara(Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), u, v0 + 0.17, u2, v0 + 0.03)


## Golpe en un punto del mundo. Devuelve cuántos ladrillos se han soltado.
func romper_en(punto: Vector3, radio: float, empuje: Vector3) -> int:
	var p := to_local(punto)
	var sueltos: Array[Vector3i] = []
	for j in celdas.y:
		for k in celdas.z:
			for i in celdas.x + 1:
				if _esta(i, j, k):
					var c := caja(i, j, k)
					if p.distance_to(p.clamp(c.position, c.end)) < radio * (0.82 + 0.3 * fposmod(sin(i * 12.9 + j * 78.2 + k * 37.7) * 43758.5, 1.0)):
						sueltos.append(Vector3i(i, j, k))
	if sueltos.is_empty():
		return 0
	for s in sueltos:
		vivos[_n(s.x, s.y, s.z)] = 0
	for s in sueltos:
		var c := caja(s.x, s.y, s.z)
		var centro := to_global(c.get_center())
		var fuera := (centro - punto).normalized()
		Escombro.ladrillo(self, [s], empuje * Juego.uno_de(0.45, 1.0) + fuera * Juego.uno_de(1.0, 3.5) + Vector3.UP * Juego.uno_de(0.5, 3.0))
	var caidos := 0
	for grupo in sin_apoyo():
		for s: Vector3i in grupo:
			vivos[_n(s.x, s.y, s.z)] = 0
		caidos += grupo.size()
		Escombro.ladrillo(self, grupo, empuje * 0.22)
	if not _pendiente:
		_pendiente = true
		rehacer.call_deferred()
	golpeada.emit(quedan())
	return sueltos.size() + caidos


func quedan() -> float:
	return vivos.count(1) / float(maxi(1, total))


func _vecinos(s: Vector3i) -> Array:
	# [ladrillo vecino, coste de apoyarse en él]: encima es gratis; de lado o colgando cuesta uno.
	var d := 0 if s.y % 2 == 1 else 1
	return [
		[Vector3i(s.x - 1 + d, s.y + 1, s.z), 0], [Vector3i(s.x + d, s.y + 1, s.z), 0],
		[Vector3i(s.x + 1, s.y, s.z), 1], [Vector3i(s.x - 1, s.y, s.z), 1],
		[Vector3i(s.x, s.y, s.z + 1), 1], [Vector3i(s.x, s.y, s.z - 1), 1],
		[Vector3i(s.x - 1 + d, s.y - 1, s.z), 1], [Vector3i(s.x + d, s.y - 1, s.z), 1],
	]


## Grupos de ladrillos que se han quedado sin apoyo hasta el suelo.
func sin_apoyo() -> Array:
	var coste := {}
	var cola: Array[Vector3i] = []
	for k in celdas.z:
		for i in celdas.x + 1:
			if _esta(i, 0, k):
				coste[Vector3i(i, 0, k)] = 0
				cola.append(Vector3i(i, 0, k))
	while not cola.is_empty():
		var s: Vector3i = cola.pop_front()
		for v: Array in _vecinos(s):
			var o: Vector3i = v[0]
			var c: int = coste[s] + v[1]
			if _esta(o.x, o.y, o.z) and c <= voladizo and c < coste.get(o, 999):
				coste[o] = c
				if v[1] == 0:
					cola.push_front(o)
				else:
					cola.append(o)
	var grupos := []
	var vistos := {}
	for j in celdas.y:
		for k in celdas.z:
			for i in celdas.x + 1:
				var s := Vector3i(i, j, k)
				if not _esta(i, j, k) or coste.has(s) or vistos.has(s):
					continue
				var grupo: Array[Vector3i] = []
				var pila: Array[Vector3i] = [s]
				vistos[s] = true
				while not pila.is_empty():
					var q: Vector3i = pila.pop_back()
					grupo.append(q)
					for v: Array in _vecinos(q):
						var o: Vector3i = v[0]
						if _esta(o.x, o.y, o.z) and not coste.has(o) and not vistos.has(o):
							vistos[o] = true
							pila.append(o)
				grupos.append(grupo)
	return grupos


func _poner_celdas(v: Vector3i) -> void:
	celdas = v.max(Vector3i.ONE)
	reponer()


func _poner_ladrillo(v: Vector3) -> void:
	ladrillo = v.max(Vector3.ONE * 0.1)
	reponer()


func _poner_hueco(v: Rect2i) -> void:
	hueco = v
	reponer()


func _poner_derruido(v: float) -> void:
	derruido = v
	reponer()


func _poner_semilla(v: int) -> void:
	semilla = v
	reponer()


func _poner_material(v: Material) -> void:
	material = v
	reponer()
