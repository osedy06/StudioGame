extends Node
## El duelo del final con el Caballero: solo le entra el contragolpe; vencido, el del héroe pega más. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/duelo.tscn
## Con FOTOS=<carpeta> y pantalla, guarda imágenes.

var _fallos := 0
var _p: Node
var _h: Heroe
var _e: Caballero
var _hz := Engine.physics_ticks_per_second
var _fotos := OS.get_environment("FOTOS")


func _ready() -> void:
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_duelo_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.espada = "templada"
	Partida.marcar("farol")
	Partida.marcar("susurro_mina")
	Juego.azar.seed = 4
	_p = load("res://escenas/principal.tscn").instantiate()
	add_child(_p)
	get_viewport().disable_3d = true
	await _pasos(3)
	_p._poner_zona(&"mina")
	_p._colocar(Transform3D(Basis(), Juego.zona.punto(78, -2.0) + Vector3.UP * 0.05))
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	_e = Juego.zona._caballero
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		if c != _e:
			c.free()
	await _pasos(5)
	await _premio()
	await _duelo()
	print("DUELO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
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
	_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": false, "bloquea": false, "carga": false}.merged(c, true)


## Frente a frente, a dos metros, con el caballero en ese estado.
func _cara_a_cara(estado: Caballero.Estado) -> void:
	_manda()
	_h.reponer()
	_h.colocar(Transform3D(Basis(), Juego.zona.punto(78, -2.0) + Vector3.UP * 0.05))
	_p.camara.colocar_en_heroe()
	_h.rumbo = PI
	_e.global_position = Vector3(78, _e._y, -4.0)
	_e.rumbo = 0.0
	_e._otra = 0
	_e._engano = false
	_e._aviso = 0.8
	await _pasos(5)
	_e._ir(estado)
	_e._pausa = 9.0


## Se cubre "antes" segundos antes de que pegue. Devuelve si lo ha abierto.
func _parar(antes: float) -> bool:
	await _cara_a_cara(Caballero.Estado.TAJO_AVISO)
	while _e.estado == Caballero.Estado.TAJO_AVISO and _e._aviso / _e._prisa() - _e.t + CuerpoCaballero.PEGA.tajo > antes:
		await _pasos(1)
	_manda({"bloquea": true})
	for i in _hz:
		await _pasos(1)
		if _e.estado == Caballero.Estado.ABIERTO:
			break
		if _e.estado == Caballero.Estado.TAJO and _e.t > 0.3:
			break
	_manda()
	return _e.estado == Caballero.Estado.ABIERTO


func _duelo() -> void:
	await _cara_a_cara(Caballero.Estado.DORMIDO)
	Juego.modo = Juego.Modo.JUGANDO
	_e.despertar()
	for i in 3:
		_e._caer_en(_e.grietas[i])
	_ver("a la tercera caída no se acaba: empieza el duelo", _e.ultima and _e.viva() and _e.estado == Caballero.Estado.CAE)
	await _pasos(int(_hz * 3.4))
	_ver("se levanta y ya no copia (%s)" % Caballero.Estado.keys()[_e.estado], _e.estado in [Caballero.Estado.DUELO, Caballero.Estado.TAJO_AVISO, Caballero.Estado.ESTOCADA_AVISO])
	await _cara_a_cara(Caballero.Estado.DUELO)
	await _foto("duelo")
	for q: String in ["golpe", "carga"]:
		await _cara_a_cara(Caballero.Estado.DUELO)
		if q == "carga":
			_h._atacar(PI, true)
		else:
			_manda({"golpe": true})
		await _pasos(int(_hz * 0.3))
		_ver("un golpe%s sin más no le hace nada" % ("" if q == "golpe" else " cargado"), _e.heridas == 0 and _e.vida == 1.0 and _e.estado != Caballero.Estado.ABIERTO)
	_ver("cubrirse pronto para, pero no lo abre", not await _parar(0.5))
	for i in 3:
		_ver("parar a tiempo lo abre", await _parar(0.1))
		if i == 0:
			await _foto("abierto")
		_manda({"golpe": true})
		for n in _hz:
			await _pasos(1)
			if _e.heridas > i:
				break
		if i == 0:
			await _foto("contra")
		_manda()
		_ver("y el contragolpe le entra (%d)" % _e.heridas, _e.heridas == i + 1)
	_ver("al tercero cae", not _e.viva() and Partida.bandera("caballero_mina"))
	for i in _hz * 7:
		await _pasos(1)
		if Juego.modo == Juego.Modo.LEYENDO:
			break
	_e._heredar()
	_ver("el héroe aprende su golpe", Partida.sabe(&"espejo"))


func _premio() -> void:
	_e.process_mode = Node.PROCESS_MODE_DISABLED
	_e.global_position.x += 8.0
	var quita := []
	for sabe: bool in [false, true]:
		Partida.habilidades = ["espejo"] if sabe else []
		_h.reponer()
		_h.colocar(Transform3D(Basis(), Juego.zona.punto(78, -2.0) + Vector3.UP * 0.05))
		var c: Esqueleto = Juego.zona.criatura(Esqueleto, 78, -3.6)
		c.vida_maxima = 50.0
		c.vida = 50.0
		await _pasos(5)
		c.descolocar(5.0)
		_h.rumbo = PI
		_h._enfrente = c
		_h.contra = 0.5
		_manda({"golpe": true})
		await _pasos(int(_hz * 0.12))
		if sabe:
			await _foto("golpe_del_espejo")
		_manda()
		await _pasos(int(_hz * 0.4))
		quita.append(50.0 - c.vida)
		c.free()
	_ver("con él el contragolpe pasa de %.1f a %.1f" % quita, quita[0] > 0.0 and quita[1] > quita[0] * 1.5)
	Partida.habilidades = []
	Partida.marcar("caballero_mina")
	Partida.guardar()
	Partida.cargar()
	_ver("quien ya lo venció lo recibe al cargar", Partida.sabe(&"espejo"))
	_ver("sale en el inventario", Inventario._aprendido().any(func(c: Dictionary) -> bool: return c.id == "espejo" and ResourceLoader.exists(c.dibujo)))
	Partida.habilidades = []
	Partida.marcar("caballero_mina", false)
	_e.process_mode = Node.PROCESS_MODE_INHERIT
