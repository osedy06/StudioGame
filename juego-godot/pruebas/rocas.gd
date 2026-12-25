extends Node
## Las rocas del claro de las campanas: se sube a ellas, tapan la onda y cortan la carga, y la bestia salta de una a otra. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/rocas.tscn
## Con FOTOS=<carpeta> y pantalla, guarda imágenes.

var _fallos := 0
var _p: Node
var _h: Heroe
var _e: Escucha
var _hz := Engine.physics_ticks_per_second
var _fotos := OS.get_environment("FOTOS")


func _ready() -> void:
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_rocas_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.hora = 0.3
	Juego.azar.seed = 3
	_p = load("res://escenas/principal.tscn").instantiate()
	add_child(_p)
	get_viewport().disable_3d = true
	await _pasos(3)
	_p._poner_zona(&"bosque")
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	_e = Juego.zona._escucha
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		if c != _e:
			c.free()
	await _pasos(5)
	await _subir()
	await _onda()
	await _bestia()
	if is_instance_valid(_e):
		_e.free()
	Partida.banderas["bestia_claro"] = true
	_p._poner_zona(&"bosque")
	await _pasos(3)
	for q in 4: # las cuatro campanas seguidas la llaman otra vez
		Juego.zona._replica("prueba%d" % q, Juego.zona.punto(50, 12))
	_ver("la revancha trae a la bestia con sus rocas", Juego.zona._escucha != null and Juego.zona._escucha.rocas.size() == Juego.zona._rocas.size() and not Juego.zona._rocas.is_empty())
	print("ROCAS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	_fallos += 0 if bien else 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(como: String) -> void:
	if _fotos == "":
		return
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_fotos, como])
	get_viewport().disable_3d = true


func _manda(c := {}) -> void:
	_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": false}.merged(c, true)


func _poner(p: Vector3) -> void:
	_h.reponer()
	_h.colocar(Transform3D(Basis(), p + Vector3.UP * 0.05))
	_p.camara.colocar_en_heroe()
	_manda()


func _rumbo(a: Vector3, b: Vector3) -> Vector2:
	var v := Basis(Vector3.UP, -Juego.giro) * ((b - a) * Vector3(1, 0, 1)).normalized()
	return Vector2(v.x, v.z)


## Con el salto de siempre: a las bajas desde el suelo; a la alta, solo desde otra.
func _subir() -> void:
	_e.process_mode = Node.PROCESS_MODE_DISABLED
	var alta: Bloque = _e.rocas[3]
	for r: Bloque in _e.rocas:
		var de := r.global_position + Vector3(0, 0, r.tamano.z / 2 + 0.9)
		de.y = Juego.suelo_en(de.x, de.z, 8.0)
		_ver("se %s desde el suelo a la roca de %.2f m" % ["salta" if r != alta else "queda corto", r.global_position.y - de.y], await _salta(de, r) == (r != alta))
	_ver("a la alta se llega desde la baja de al lado", await _salta(_e.rocas[2].global_position, alta))
	await _foto("alta")


func _salta(de: Vector3, a: Bloque) -> bool:
	_poner(de)
	await _pasos(10)
	_manda({"mueve": _rumbo(de, a.global_position), "salta": true, "corre": true})
	await _pasos(1)
	for i in _hz:
		_manda({"mueve": _rumbo(_h.global_position, a.global_position) if _h.global_position.distance_to(a.global_position) > 0.7 else Vector2.ZERO, "corre": true})
		await _pasos(1)
	_manda()
	return _h.is_on_floor() and absf(_h.global_position.y - a.global_position.y) < 0.1


func _onda() -> void:
	var o := Juego.zona.punto(50, 12.5) as Vector3
	for como: String in ["quieto", "salta", "roca"]:
		_poner(Juego.zona.punto(53.5, 15.5) if como != "roca" else _e.rocas[1].global_position)
		await _pasos(20)
		var antes := _h.corazones
		Efectos.onda(o, 7.5, 8.0, 0.5)
		var lejos := Vector2(_h.global_position.x - o.x, _h.global_position.z - o.z).length()
		var salto := false
		for i in _hz:
			await _pasos(1)
			var ya := como == "salta" and not salto and 0.5 + 8.0 * i / _hz > lejos - 1.7
			_manda({"salta": ya})
			salto = salto or ya
			if como == "salta" and i == int(_hz * 0.35):
				await _foto("onda")
		_ver("la onda %s" % {"quieto": "alcanza a quien se queda en el suelo", "salta": "se pasa de un salto", "roca": "no llega a lo alto de una roca"}[como], (_h.corazones < antes) == (como == "quieto"))


func _bestia() -> void:
	_e.process_mode = Node.PROCESS_MODE_INHERIT
	# carga contra una roca
	_poner(_e.rocas[1].global_position * Vector3(1, 0, 1) + Vector3(2.6, _e._casa.origin.y, 0))
	_e.global_position = _e.rocas[1].global_position * Vector3(1, 0, 1) + Vector3(-6.0, _e._casa.origin.y, 0)
	_e.rumbo = PI / 2
	_e.ruido = _h.global_position
	_e._recorrido = 0.0
	_e._tope = 12.0
	_e._ir(Escucha.Estado.CARGA)
	while _e.estado == Escucha.Estado.CARGA:
		await _pasos(1)
	_ver("una roca le corta la carga", _e.global_position.x < _e.rocas[1].global_position.x and _h.corazones == _h.maximo())
	# hacia una campana, por encima de la roca
	var c: Campana
	for q: Campana in get_tree().get_nodes_in_group(&"campanas"):
		if q.clase in Mundo.actual.campanas_buenas:
			c = q
	_e.rocas[0].global_position = c.global_position + Vector3(0, 0.8, 3.5)
	_e.global_position = c.global_position + Vector3(0, 0, 7.0)
	_poner(Juego.zona.punto(50, 17.5))
	await _pasos(3)
	_e._campana = c
	_e._desconfia = false
	_e._ir(Escucha.Estado.CARGA)
	for i in _hz * 2:
		await _pasos(1)
		if _e.estado != Escucha.Estado.CARGA:
			break
	_ver("hacia una campana pasa por encima", _e.estado == Escucha.Estado.CHOQUE)
	# quien se sube a la alta no está a salvo
	_poner(_e.rocas[3].global_position)
	_e.global_position = Juego.zona.punto(50, 13)
	_e._y = _e._casa.origin.y
	_e.ruido = _h.global_position
	_e._decidir()
	_ver("si suena en lo alto de una roca, salta", _e.estado == Escucha.Estado.SALTO_AVISO)
	await _pasos(int(_hz * 0.45))
	await _foto("agazapada")
	while _e.estado == Escucha.Estado.SALTO_AVISO:
		await _pasos(1)
	await _pasos(int(_hz * 0.4))
	await _foto("salta")
	while _e.estado == Escucha.Estado.SALTO:
		await _pasos(1)
	_ver("cae encima de la roca y hiere", _e.estado == Escucha.Estado.ENCIMA and _h.corazones < _h.maximo())
	_poner(Juego.zona.punto(46, 13.5))
	await _pasos(int(_hz * 0.3))
	await _foto("encima")
	_e.oir(_h.global_position, 99.0)
	for i in _hz * 6:
		await _pasos(1)
		if _e.estado == Escucha.Estado.CAE:
			break
	_ver("y desde allí salta al suelo", _e.estado == Escucha.Estado.CAE)
	await _pasos(int(_hz * 0.3))
	await _foto("cae")
	await _pasos(int(_hz * 1.0))
	_ver("vuelve a pisar el suelo", absf(_e.global_position.y - _e._casa.origin.y) < 0.1)
