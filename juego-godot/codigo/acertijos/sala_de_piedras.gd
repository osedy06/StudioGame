class_name SalaDePiedras
extends Node3D
## Tres piedras y tres huecos. Las piedras se empujan, pero no se pueden arrastrar de vuelta: para eso está la palanca.
## El nodo va en el centro de la primera celda (noroeste).

const LADO := 2.0

var _d := {}
var _piedras: Array[Piedra] = []
var _huecos := {}
var _t_puerta := 0.0
var _recien := 2.0


class Piedra extends Interactivo:
	var celda := Vector2i.ZERO
	var sala: SalaDePiedras
	var _t: Tween

	func _ready() -> void:
		accion = "Empujar"
		radio = 2.7
		var m := Malla.new()
		m.caja(Vector3(-0.92, 0, -0.92), Vector3(0.92, 1.15, 0.92), Vector2(1.9, 1.15))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/muro.tres"))
		add_child(mi)
		var tapa := Piezas.caja(Vector3(1.94, 0.14, 1.94), load("res://materiales/borde.tres"))
		tapa.position.y = 1.15
		add_child(tapa)
		add_child(Piezas.choque(Vector3(1.9, 2.4, 1.9)))

	## Hacia dónde la empujaría quien está ahí, o cero si no está bien colocado.
	func hacia(quien: Node3D) -> Vector2i:
		var d := sala.celda_de(quien.global_position)
		return celda - d if (celda - d).length_squared() == 1 else Vector2i.ZERO

	func disponible(quien: Node3D) -> bool:
		return super(quien) and hacia(quien) != Vector2i.ZERO and not Enigmas.resuelto("piedras") and not (_t and _t.is_running())

	func usar() -> void:
		sala.empujar(self, hacia(Juego.heroe))

	func ir(a: Vector2i, tarda: float) -> void:
		celda = a
		if _t:
			_t.kill()
		_t = create_tween()
		_t.tween_property(self, "position", sala.lugar(a), tarda).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _ready() -> void:
	add_to_group(&"cambia_en_cada_vida")
	_d = Enigmas.piedras(Partida.vida)
	var hecho := Enigmas.resuelto("piedras")
	for c: Vector2i in _d.huecos:
		var marco := Piezas.caja(Vector3(1.9, 0.06, 1.9), load("res://materiales/borde.tres"))
		marco.position = lugar(c)
		add_child(marco)
		var m := Piezas.brillante(Color(0.25, 0.12, 0.05), 0.4)
		var f := Piezas.caja(Vector3(1.4, 0.08, 1.4), m)
		f.position = lugar(c)
		add_child(f)
		_huecos[c] = m
	for i in _d.piedras.size():
		var p := Piedra.new()
		p.sala = self
		p.celda = _d.huecos[i] if hecho else _d.piedras[i]
		p.position = lugar(p.celda)
		add_child(p)
		_piedras.append(p)
	_mirar()


func lugar(c: Vector2i) -> Vector3:
	return Vector3(c.x * LADO, 0, c.y * LADO)


func celda_de(p: Vector3) -> Vector2i:
	var q := to_local(p)
	return Vector2i(roundi(q.x / LADO), roundi(q.z / LADO))


func columnas() -> Array:
	return _d.columnas if not _d.is_empty() else Enigmas.piedras(Partida.vida).columnas


func celdas() -> Array:
	return _piedras.map(func(p: Piedra) -> Vector2i: return p.celda)


func empujar(p: Piedra, hacia: Vector2i) -> void:
	if hacia == Vector2i.ZERO or not Enigmas.empuja(_d, celdas(), p.celda, hacia):
		Sonido.tocar("bloqueo", 0.4)
		return
	Sonido.tocar("derrumbe", 0.35)
	Efectos.polvo(p.global_position, 6, 0.8, 0.4)
	p.ir(p.celda + hacia, AjustesAcertijos.leer().empuje_tarda)
	_mirar()


func devolver() -> void:
	if Enigmas.resuelto("piedras"):
		return
	Sonido.tocar("derrumbe", 0.6)
	Juego.sacudir(0.2)
	for i in _piedras.size():
		_piedras[i].ir(_d.piedras[i], 0.6)
	_mirar()


func _mirar() -> void:
	var estan := celdas()
	var cuantos := 0
	for c: Vector2i in _huecos:
		var si := c in estan
		cuantos += int(si)
		_huecos[c].emission = Color(1.0, 0.7, 0.3) if si else Color(0.25, 0.12, 0.05)
		_huecos[c].emission_energy_multiplier = 2.0 if si else 0.4
	if cuantos == _huecos.size():
		Piezas.resolver("piedras")


## Al volver a abrir la partida las piedras están en su sitio del principio. Si el héroe se guardó donde ahora hay una,
## o en un rincón que ellas cierran, se le lleva a la puerta.
func _physics_process(delta: float) -> void:
	_recien -= delta
	_t_puerta -= delta
	if _t_puerta > 0.0 or not is_instance_valid(Juego.heroe) or Juego.modo != Juego.Modo.JUGANDO:
		return
	_t_puerta = 0.0 if _recien > 0.0 else 0.5 # al abrir, enseguida: la piedra empuja al héroe y puede sacarlo por debajo del suelo
	var c := celda_de(Juego.heroe.global_position)
	if absf(to_local(Juego.heroe.global_position).y) > 3.0 or not Rect2i(Vector2i.ZERO, _d.tamano).has_point(c) or c in _d.columnas:
		return
	if _piedras.any(func(p: Piedra) -> bool: return p._t and p._t.is_running()):
		return
	var en_piedra := _piedras.any(func(p: Piedra) -> bool:
		var q := (to_local(Juego.heroe.global_position) - p.position).abs()
		return q.x < 1.1 and q.z < 1.1) # de pie a su lado, el cuerpo no deja acercarse tanto
	if en_piedra or c in celdas() or not Enigmas.anda_piedras(_d, celdas()).has(c):
		Juego.heroe.colocar(Transform3D(Basis(), to_global(lugar(Enigmas.puerta_piedras(_d))) + Vector3.UP * 0.1))
