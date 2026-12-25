class_name SueloQueCede
extends Node3D
## Sala de losas iguales: casi todas ceden. En la entrada hay una maqueta con las gastadas, orientada
## igual que el suelo de verdad. Al pisar la primera buena la maqueta se tapa y la cámara mira desde arriba: hay que
## llevar el camino en la memoria.
## El nodo va en la esquina noroeste de las losas. Aviso: aquí se ve la solución.

const LADO := 2.0
const MINI := 0.36

var maqueta := Vector3.ZERO        ## centro de la maqueta, medido desde el nodo
var vuelve := &"losas"             ## entrada de la zona adonde se vuelve al caer
var _d := {}
var _ultima := Vector2i(-9, -9)
var _cae := false
var _arriba := false               ## cruzando: vista desde arriba y maqueta tapada
var _tapa: MeshInstance3D
var _rastro: Array[Node3D] = []    ## las losas ya pisadas, encendidas hasta que se sale o se cae


func _ready() -> void:
	add_to_group(&"cambia_en_cada_vida")
	_d = Enigmas.losas(Partida.vida)
	var az := RandomNumberGenerator.new()
	az.seed = 5
	var piedra := StandardMaterial3D.new()
	piedra.albedo_texture = load("res://arte/suelo/roca.png")
	piedra.albedo_color = Color(0.92, 0.9, 1.0)
	piedra.vertex_color_use_as_albedo = true
	piedra.uv1_triplanar = true
	piedra.uv1_world_triplanar = true
	piedra.uv1_scale = Vector3.ONE / 3.0
	piedra.roughness = 1.0
	var junta := Piezas.caja(Vector3(Enigmas.LOSAS.x * LADO, 0.02, Enigmas.LOSAS.y * LADO), StandardMaterial3D.new())
	junta.mesh.material.albedo_color = Color(0.03, 0.03, 0.05)
	junta.position = Vector3(Enigmas.LOSAS.x, 0.02, Enigmas.LOSAS.y) * Vector3(LADO / 2, 1, LADO / 2)
	add_child(junta)
	var m := Malla.new()
	for x in Enigmas.LOSAS.x:
		for y in Enigmas.LOSAS.y:
			var c := centro(Vector2i(x, y))
			m.caja(c + Vector3(-0.94, -0.05, -0.94), c + Vector3(0.94, 0.07 + az.randf() * 0.02, 0.94), Vector2(2.818, 1.36))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(piedra)
	add_child(mi)
	_hacer_maqueta()


func centro(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * LADO, 0, (c.y + 0.5) * LADO)


func _mini(c: Vector2i) -> Vector3:
	return maqueta + Vector3((c.x + 0.5) * MINI - Enigmas.LOSAS.x * MINI / 2, 0.86, (c.y + 0.5) * MINI - Enigmas.LOSAS.y * MINI / 2)


func _hacer_maqueta() -> void:
	var ancho := Enigmas.LOSAS.x * MINI + 1.0
	var pie := Piezas.caja(Vector3(ancho, 0.8, Enigmas.LOSAS.y * MINI + 0.3), load("res://materiales/borde.tres"))
	pie.position = maqueta + Vector3.UP * 0.4
	add_child(pie)
	var s := Piezas.choque(Vector3(ancho, 2.0, Enigmas.LOSAS.y * MINI + 0.3))
	s.position = maqueta
	add_child(s)
	var gastada := StandardMaterial3D.new()
	gastada.albedo_color = Color(0.86, 0.80, 0.68)
	var aspera := StandardMaterial3D.new()
	aspera.albedo_color = Color(0.30, 0.29, 0.36)
	for x in Enigmas.LOSAS.x:
		for y in Enigmas.LOSAS.y:
			var c := Vector2i(x, y)
			var si: bool = c in _d.camino
			var t := Piezas.caja(Vector3(MINI * 0.88, 0.06 if si else 0.12, MINI * 0.88), gastada if si else aspera)
			t.position = _mini(c)
			add_child(t)
	for q: Array in [[Vector2i(-1, 0), Color(1.0, 0.45, 0.1)], [Vector2i(-1, Enigmas.LOSAS.y - 1), Color(0.3, 0.75, 1.0)]]:
		var marca := Piezas.caja(Vector3(0.2, 0.34, 0.2), Piezas.brillante(q[1], 1.6))
		marca.position = _mini(q[0]) + Vector3.UP * 0.1
		add_child(marca)
	_tapa = Piezas.caja(Vector3(Enigmas.LOSAS.x * MINI + 0.06, 0.2, Enigmas.LOSAS.y * MINI + 0.06), load("res://materiales/borde.tres"))
	_tapa.position = maqueta + Vector3.UP * 0.9
	_tapa.visible = false
	add_child(_tapa)


func casilla(p: Vector3) -> Vector2i:
	var q := to_local(p)
	return Vector2i(int(floor(q.x / LADO)), int(floor(q.z / LADO)))


func _physics_process(_delta: float) -> void:
	var h := Juego.heroe
	if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h) or not h.vivo or not h.is_on_floor():
		return
	_cae = false
	var c := casilla(h.global_position)
	var fila: bool = c.y >= 0 and c.y < Enigmas.LOSAS.y
	if fila and c.x == -1 and not Enigmas.resuelto("losas"):
		Piezas.resolver("losas")
		_cruzar(false)
		for q: Vector2i in _d.camino:
			_brilla(q, 3.0)
	if not fila or c.x < 0 or c.x >= Enigmas.LOSAS.x:
		_cruzar(false)
		_ultima = c
		return
	if c in _d.camino or Enigmas.resuelto("losas"):
		if c != _ultima:
			Sonido.tocar("piedra", 0.45)
			_brilla(c, 1.4)
			if not Enigmas.resuelto("losas"):
				_cruzar(true)
				_deja_rastro(c)
		_ultima = c
		return
	var q := to_local(h.global_position) - centro(c)
	if LADO / 2 - maxf(absf(q.x), absf(q.z)) < AjustesAcertijos.leer().margen_losa or _cae:
		return
	_cae = true
	_ultima = Vector2i(-9, -9)
	var hueco := Piezas.caja(Vector3(1.9, 0.02, 1.9), StandardMaterial3D.new())
	hueco.mesh.material.albedo_color = Color(0.01, 0.0, 0.02)
	hueco.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hueco.position = centro(c) + Vector3.UP * 0.1
	add_child(hueco)
	get_tree().create_timer(1.2).timeout.connect(hueco.queue_free)
	_cruzar(false)
	Juego.caer.emit(vuelve)


## Empieza o termina de cruzar. Al empezar se para un momento, para que nadie caiga mientras la cámara sube.
func _cruzar(si: bool) -> void:
	if si == _arriba:
		return
	_arriba = si
	_tapa.visible = si
	if not si:
		Juego.mirar_desde_arriba.emit(Vector3.ZERO, 0.0)
		for b in _rastro:
			b.queue_free()
		_rastro.clear()
		return
	Juego.mirar_desde_arriba.emit(to_global(Vector3(Enigmas.LOSAS.x, 0, Enigmas.LOSAS.y) * LADO / 2), Enigmas.LOSAS.x * LADO / 2 + 1.0)
	Juego.modo = Juego.Modo.LEYENDO
	await get_tree().create_timer(0.75).timeout
	if Juego.modo == Juego.Modo.LEYENDO:
		Juego.modo = Juego.Modo.JUGANDO


func _deja_rastro(c: Vector2i) -> void:
	var b := Piezas.caja(Vector3(1.8, 0.01, 1.8), Piezas.brillante(Color(1.0, 0.8, 0.5, 0.22), 0.25))
	b.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.position = centro(c) + Vector3.UP * 0.1
	add_child(b)
	_rastro.append(b)


func _brilla(c: Vector2i, dura: float) -> void:
	var m := Piezas.brillante(Color(1.0, 0.85, 0.55, 0.5), 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var b := Piezas.caja(Vector3(1.8, 0.01, 1.8), m)
	b.position = centro(c) + Vector3.UP * 0.105
	add_child(b)
	var t := create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, dura)
	t.tween_callback(b.queue_free)
