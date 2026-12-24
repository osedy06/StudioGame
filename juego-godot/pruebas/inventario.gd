extends Node
## El inventario: qué enseña, cómo se abre y se cierra, y que lo nuevo se señala una vez. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/inventario.tscn

var _fallos := 0
var _e: Node


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_inventario.json"
	Partida.nueva("Prueba", 0)
	_reglas()
	_partida_de_antes()
	Partida.nueva("Prueba", 0)
	Partida.marcar("bestia_plaza")
	_e = load("res://escenas/principal.tscn").instantiate()
	_e.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_e)
	await _pasos(3)
	_e._poner_zona(&"robleda")
	Juego.modo = Juego.Modo.JUGANDO
	await _pasos(20)
	await _escudo()
	await _teclas()
	await _pelea()
	print("INVENTARIO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ids() -> Array:
	var r := []
	for a: Dictionary in Inventario.apartados():
		for c: Dictionary in a.cosas:
			r.append(c.id)
			if not ResourceLoader.exists(c.dibujo) or c.nombre == "" or c.texto == "":
				_ver("a %s le falta algo" % c.id, false)
	return r


func _reglas() -> void:
	_ver("al empezar solo está la espada, y no es nueva", _ids() == ["espada_vieja"] and not Inventario.es_nuevo("espada_vieja"))
	Partida.habilidades = ["bloquear", "dash", "ligero"]
	Partida.espada = "templada"
	for m: String in Partida.materiales:
		Partida.materiales[m] = 1
	for b: String in ["farol", "balanza", "cascabel"]:
		Partida.banderas[b] = true
	for n in [1, 2, 3]:
		Partida.herramientas = {"hacha": {"nivel": n, "uso": 0.0}, "pico": {"nivel": n, "uso": 0.0}}
		_ver("con todo, nivel %d, salen las 15 cosas" % n, _ids().size() == 15)
	Partida.robado["bloquear"] = true
	_ver("lo que te han quitado no sale", not _ids().has("escudo"))
	Partida.robado.clear()
	Partida.materiales.madera = Recursos.ajustes.bolsa.madera
	var bolsa: Array = Inventario.apartados()[2].cosas
	_ver("se dice cuando no cabe más", bolsa[0].llena and not bolsa[1].llena)


## Una partida guardada con la 0.10.1 no trae lo del inventario.
func _partida_de_antes() -> void:
	Partida.nueva("Prueba", 0)
	Partida.habilidades = ["bloquear"]
	Partida.guardar()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Partida.ruta))
	d.erase("inventario_visto")
	var f := FileAccess.open(Partida.ruta, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	Partida.nueva("Otra", 0)
	Partida.cargar()
	_ver("quien ya tenía el escudo lo encuentra señalado", Partida.nombre == "Prueba" and _ids().has("escudo") and Inventario.es_nuevo("escudo"))


## El escudo se recoge en el bosque, sale en el inventario y se ve al cubrirse.
func _escudo() -> void:
	_e._poner_zona(&"bosque")
	await _pasos(10)
	Juego.zona._escudo_del_centinela(Juego.heroe.global_position)
	for h: Node in get_tree().get_nodes_in_group(&"interactivos"):
		if h is Cosas.Hallazgo and h.id == "escudo":
			h.usar()
			break
	await _pasos(3)
	_ver("al recoger el escudo se dice dónde queda", "inventario" in "".join(_e.hud.paneles._paginas))
	while _e.hud.paneles.ocupado():
		_e.hud.paneles._pasar()
	_ver("el escudo está en el inventario", _ids().has("escudo"))
	var visto: Array[Node] = _e.find_children("*", "Escudo", true, false)
	_ver("sin cubrirse no se ve", visto.size() == 1 and not visto[0].visible)
	Juego.heroe.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "bloquea": true}
	await _pasos(20)
	_ver("al cubrirse se ve", visto[0].visible)
	Juego.heroe.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "bloquea": false}
	await _pasos(20)
	_ver("al bajar la guardia se guarda", not visto[0].visible)
	Juego.heroe.control = {}
	_e._poner_zona(&"robleda")
	await _pasos(10)


func _tecla(k: Key) -> void:
	for baja: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = baja
		Input.parse_input_event(e)
		await _pasos(30)


func _teclas() -> void:
	var p: Paneles = _e.hud.paneles
	for k: Key in [KEY_I, KEY_TAB]:
		await _tecla(k)
		_ver("%s lo abre y el mundo espera" % OS.get_keycode_string(k), p._inventario and get_tree().paused)
		await _tecla(k)
		_ver("%s lo cierra y el juego sigue" % OS.get_keycode_string(k), not p.ocupado() and not get_tree().paused and Juego.modo == Juego.Modo.JUGANDO)
	_ver("al abrirlo deja de ser nuevo", not Inventario.es_nuevo("escudo"))
	Partida.herramientas.hacha.nivel = 1
	p.abrir_inventario()
	await _pasos(30)
	_ver("empieza en lo nuevo", String(get_viewport().gui_get_focus_owner().name) == "hacha1")
	await _tecla(KEY_ESCAPE)
	_ver("Esc lo cierra sin abrir la pausa", not p.ocupado() and Juego.modo == Juego.Modo.JUGANDO)
	p.abrir_almacen()
	await _pasos(30)
	await _tecla(KEY_TAB)
	_ver("Tab no cierra el almacén", p.ocupado())
	p._cerrar()
	_e.hud.alternar_pausa()
	_ver("en la pausa hay un botón", _e.hud._boton_inventario.visible)
	_e.hud._boton_inventario.pressed.emit()
	await _pasos(3)
	_ver("el botón de la pausa lo abre", p._inventario and not _e.hud.pausa.visible)
	p._cerrar()
	p.abrir_cuaderno()
	await _pasos(3)
	_ver("el cuaderno sigue abriéndose", p.ocupado())
	p._cerrar()


func _pelea() -> void:
	Partida.banderas.erase("bestia_plaza")
	_e._poner_zona(&"robleda")
	await _pasos(10)
	Juego.criatura = get_tree().get_nodes_in_group(&"criaturas").filter(func(c: Node) -> bool: return c is Bestia)[0]
	Juego.criatura.despertar()
	await _pasos(5)
	_ver("la bestia está despierta", Juego.en_pelea())
	await _tecla(KEY_I)
	_ver("en plena pelea no se abre", not _e.hud.paneles.ocupado())
