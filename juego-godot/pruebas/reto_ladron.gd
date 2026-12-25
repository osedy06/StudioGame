extends Node
## El duelo limpio con el Ladrón: se acepta hablando, no roba, nadie muere, y al ganar enseña el remate. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/reto_ladron.tscn
## Con FOTOS=<carpeta> y pantalla, guarda imágenes.

var _fallos := 0
var _p: Node
var _h: Heroe
var _e: Ladron
var _hz := Engine.physics_ticks_per_second
var _fotos := OS.get_environment("FOTOS")
var _dicho: Array = []


func _ready() -> void:
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_reto_ladron_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.marcar("ladron_visto")
	Partida.hora = 0.3
	Juego.azar.seed = 4
	_p = load("res://escenas/principal.tscn").instantiate()
	add_child(_p)
	get_viewport().disable_3d = true
	await _pasos(3)
	_p._poner_zona(&"bosque")
	_p._colocar(Transform3D(Basis(), Juego.zona.punto(56, 93.0) + Vector3.UP * 0.05))
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.free()
	_e = Juego.zona.criatura(Ladron, 56, 90)
	await _pasos(5)
	await _perder()
	await _ganar()
	print("RETO LADRON: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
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
	_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": false, "bloquea": false}.merged(c, true)


func _hasta(estado: Ladron.Estado, tope := 4.0) -> bool:
	for i in int(_hz * tope):
		if _e.estado == estado:
			return true
		await _pasos(1)
	return false


func _perder() -> void:
	_manda()
	_h.corazones = 4
	_e.retar()
	_ver("empieza el duelo sin contar como pelea a traición", _e.duelo and _e.despierta() and not Partida.bandera("ladron_pego"))
	_e.recibir_espada(1.0, _h.global_position)
	_ver("para el espadazo y no se queda con la espada", _e.golpes == 0 and not _h.desarmado and _e.libres() == 4)
	_h.corazones = 1
	_h.invulnerable = 0.0
	_h.recibir_golpe(_e.global_position, 1.0)
	await _pasos(5)
	_ver("con el último corazón se acaba, y nadie muere", _h.vivo and not _e.duelo and not _e.despierta())
	_ver("y recupera los corazones que tenía", _h.corazones == 4)
	_ver("sin premio", not Partida.sabe(&"remate"))


func _ganar() -> void:
	for i in _hz * 6: # espera a que hable al ganar y lo cierra: abierto, el juego está en pausa
		if Juego.modo == Juego.Modo.LEYENDO:
			break
		await _pasos(1)
	_p.hud.paneles._cerrar()
	await _pasos(2)
	_h.reponer()
	_h.corazones = 5
	_e.retar()
	_h.colocar(Transform3D(Basis(), Juego.zona.punto(56, 91.8) + Vector3.UP * 0.05))
	_p.camara.colocar_en_heroe()
	for c in 3:
		_h.invulnerable = 99.0
		_e._armar_tajos()
		_e.caidas = c
		var tajos := 0
		while _e.estado in [Ladron.Estado.TAJOS_AVISO, Ladron.Estado.TAJOS]:
			tajos = maxi(tajos, _e._hecho)
			await _pasos(1)
		if _e.estado == Ladron.Estado.GIRO_AVISO: # a veces acaba girando
			_e._rematar()
		_ver("tres tajos y salta (%d)" % tajos, tajos == 3 and _e.estado == Ladron.Estado.REMATE)
		if c == 0:
			await _pasos(int(_hz * 0.26))
			await _foto("salta")
			await _pasos(int(_hz * 0.24))
			await _foto("baja")
		await _hasta(Ladron.Estado.CLAVADO)
		if c == 0:
			await _pasos(int(_hz * 0.3))
			await _foto("clavado")
		for n in _e.ajustes.golpes:
			_e.recibir_espada(1.0, _h.global_position)
		_ver("con las armas clavadas le entran los golpes (%d)" % _e.caidas, _e.caidas == c + 1)
		if _e.viva():
			_e._ir(Ladron.Estado.RONDA)
	_h.corazones = 2
	for i in _hz * 6:
		await _pasos(1)
		if Juego.modo == Juego.Modo.LEYENDO:
			break
	await _pasos(10)
	await _foto("vencido")
	_ver("al ganar habla y devuelve los corazones", Juego.modo == Juego.Modo.LEYENDO and _h.corazones == 5)
