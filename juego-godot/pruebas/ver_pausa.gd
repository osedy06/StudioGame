extends Node
## Prueba la pausa, la configuración y el cierre de los diálogos, con pulsaciones de verdad: -- [carpeta para las imágenes]

var _e: Node
var _fallos := 0
var _carpeta := ""


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_carpeta = a[0] if not a.is_empty() else ""
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_prueba.json"
	Partida.nueva("Prueba", 3)
	Controles.de_fabrica()
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(5)
	_e._poner_zona(&"robleda")
	_e._colocar(Juego.zona.entradas[&"inicio"])
	Juego.modo = Juego.Modo.JUGANDO
	_e.camara.colocar_en_heroe()
	await _pasos(20)
	await _solo_con_mando()
	await _cuaderno()
	await _mirada()
	await _dialogo()
	await _controles()
	_sonido()
	await _giro()
	await _imagenes()
	await _palanca()
	Controles.de_fabrica()
	for b: StringName in [&"Musica", &"Efectos"]:
		Sonido.poner_nivel(b, Sonido.NORMAL)
	print("PAUSA: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Todos los menús, sin tocar el teclado.
func _solo_con_mando() -> void:
	var hud: Node = _e.hud
	var foco := func() -> String:
		var f := get_viewport().gui_get_focus_owner()
		return String(f.name) if f else ""
	await _pulsa("b:6")
	_ver("mando: Start abre la pausa y nombra A y B", hud.pausa.visible and hud._ayuda.visible and hud._ayuda.text.contains(Controles.nombre_de("b:0")) and hud._ayuda.text.contains(Controles.nombre_de("b:1")))
	await _fotografiar("mando_pausa")
	await _pulsa("b:12")
	await _pulsa("a:1:1")
	_ver("mando: cruceta y palanca bajan (%s)" % foco.call(), foco.call() == "Ajustes")
	await _pulsa("b:0")
	_ver("mando: A abre la configuración", hud.ajustes.visible)
	await _pulsa("b:12")
	var barra := get_viewport().gui_get_focus_owner() as HSlider
	var antes := barra.value if barra else -1.0
	await _pulsa("b:13")
	_ver("mando: la barra se mueve", barra != null and barra.value < antes)
	Sonido.poner_nivel(&"Master", 1.0)
	await _pulsa("b:10")
	_ver("mando: R1 pasa a Controles", hud.ajustes._cual == 1)
	await _pulsa("b:12")
	await _pulsa("b:0")
	_ver("mando: A pide un botón nuevo", hud.ajustes._pide != null)
	await _pulsa(Controles.ESC)
	await get_tree().create_timer(0.3).timeout
	await _pulsa("b:1")
	_ver("mando: B vuelve a la pausa", not hud.ajustes.visible and hud.pausa.visible)
	await _pulsa("b:12")
	await _pulsa("b:0")
	_ver("mando: A abre los créditos", hud.creditos.visible)
	await _pulsa("b:1")
	_ver("mando: B los cierra", not hud.creditos.visible and hud.pausa.visible)
	await _pulsa("b:1")
	_ver("mando: B vuelve al juego", Juego.modo == Juego.Modo.JUGANDO and not hud.pausa.visible)
	await get_tree().create_timer(0.3).timeout
	var elegido := []
	Juego.conversar("Prueba", ["Una página.", "Otra."], null, func() -> void:
		Juego.elegir("¿Qué haces?", [{"texto": "Uno", "puede": true, "pega": "", "hace": func() -> void: elegido.append(1)}, {"texto": "Dos", "puede": true, "pega": "", "hace": func() -> void: elegido.append(2)}]), false)
	await get_tree().create_timer(0.6).timeout
	_ver("mando: la charla nombra A (%s)" % hud.paneles._dialogo._sigue.text, hud.paneles._dialogo._sigue.text.begins_with(Controles.nombre_de("b:0") + " · Seguir"))
	await _fotografiar("mando_charla")
	await _pulsa("b:0")
	await get_tree().create_timer(0.4).timeout
	await _pulsa("b:0")
	await get_tree().create_timer(0.3).timeout
	_ver("mando: tras la charla salen las opciones, sin elegir sola", hud.paneles.ocupado() and not hud.paneles.en_dialogo() and elegido.is_empty())
	await _fotografiar("mando_opciones")
	await _pulsa("b:12")
	await _pulsa("b:0")
	_ver("mando: se elige la segunda", elegido == [2] and not hud.paneles.ocupado())
	await get_tree().create_timer(0.3).timeout
	for abre: String in ["b:11", "b:4", "b:8"]:
		await _pulsa(abre)
		var abierto: bool = hud.paneles.ocupado()
		await get_tree().create_timer(0.3).timeout
		await _pulsa("b:1")
		_ver("mando: %s se abre y B lo cierra" % Controles.nombre_de(abre), abierto and not hud.paneles.ocupado() and Juego.modo == Juego.Modo.JUGANDO)
		await get_tree().create_timer(0.3).timeout
	hud.alternar_pausa()
	get_viewport().gui_get_focus_owner().release_focus()
	await _pulsa("b:12")
	_ver("mando: sin nada elegido, coge el primero", foco.call() == "Seguir")
	await _pulsa("b:0")
	_ver("mando: A sigue jugando", Juego.modo == Juego.Modo.JUGANDO)
	await _pulsa("k:71")
	_ver("al tocar el teclado cambian los nombres", Controles.aceptar() == "Intro")
	# empezar una partida, sin escribir
	var nuevo := [""]
	hud.paneles.comenzar.connect(func(n: String, _m: int, _a: Dictionary) -> void: nuevo[0] = n, CONNECT_ONE_SHOT)
	for c: Object in hud.comenzar.get_connections().map(func(x: Dictionary) -> Object: return x.callable.get_object()):
		hud.comenzar.disconnect(Callable(c, "_nueva"))
	hud.paneles.preguntar_quien()
	await get_tree().create_timer(0.3).timeout
	await _pulsa("b:0")
	await get_tree().create_timer(0.3).timeout
	await _pulsa("b:0")
	hud.paneles.find_children("*", "PanelAspecto", true, false)[0].get_parent().get_child(-1).get_child(-1).grab_focus() # Seguir
	await _pulsa("b:0")
	await get_tree().create_timer(0.3).timeout
	await _pulsa("b:0")
	_ver("mando: se puede empezar partida (%s)" % nuevo[0], nuevo[0] == "Viajero")
	await get_tree().create_timer(0.3).timeout


## El libro, solo con el mando: portada, hojas y pestañas, sin nombrar lo que no se ha pisado.
func _cuaderno() -> void:
	var antes := [Partida.notas, Partida.mapas]
	Partida.notas = []
	for i in 34: # como las guardaba el juego de antes, sin decir dónde
		Partida.notas.append({"quien": "Lápida" if i % 2 else "Poste del camino", "texto": "Nota número %d, bastante larga para que ocupe un par de renglones de la hoja." % i, "vida": 0 if i < 12 else 1})
	Partida.notas.append({"quien": "Farol del espejo", "texto": "Bajo ella, tu sombra tarda un instante en seguirte. (Encender y apagar: R, o el joystick izquierdo.)", "vida": 1})
	Partida.notas.append({"quien": "Cofre", "texto": "Te sientes más entero.", "vida": 1})
	Partida.mapas = {"robleda": antes[1].get("robleda", {}), "mina": {}}
	Partida.vida = 1
	Cuaderno._visto = false
	await _pulsa("b:11")
	var c: Cuaderno = _e.hud.paneles._abierto.get_child(0)
	_ver("cuaderno: empieza por la portada", c.zona == "")
	await get_tree().create_timer(0.3).timeout
	await _fotografiar("cuaderno_portada")
	await _pulsa("b:0")
	_ver("cuaderno: A lo abre por donde está", c.zona == "robleda" and c.pagina == 0)
	_ver("cuaderno: solo lo ya pisado tiene pestaña, y las lápidas de antes van al cementerio", c.zonas == ["robleda", "mina", "cementerio"])
	await get_tree().create_timer(0.3).timeout
	await _fotografiar("cuaderno_hojas")
	var hojas: int = c._hojas.robleda.size()
	await _pulsa("b:14")
	_ver("cuaderno: a la derecha pasa la hoja (%d)" % hojas, hojas > 2 and c.pagina == 2)
	await _pulsa("b:12")
	_ver("cuaderno: abajo cambia de territorio", c.zona == "mina")
	_ver("cuaderno: lo que no decía dónde va con lo anterior", c._hojas.mina[0].size() == 2)
	_ver("cuaderno: nombra el botón de ahora", c._hojas.mina[0][0].text.contains(Controles.nombre(&"farol", true)) and not c._hojas.mina[0][0].text.contains("joystick"))
	await get_tree().create_timer(0.3).timeout
	await _fotografiar("cuaderno_mina")
	await _pulsa("b:13")
	_ver("cuaderno: a la izquierda vuelve a la última de Robleda", c.zona == "robleda" and c.pagina >= hojas - 2)
	await _pulsa("b:1")
	_ver("cuaderno: B lo cierra", not _e.hud.paneles.ocupado())
	Partida.vida = 0
	Partida.notas = antes[0]
	Partida.mapas = antes[1]
	await get_tree().create_timer(0.3).timeout


## Bajar y acercar la cámara, y volver.
func _mirada() -> void:
	var c: Camera3D = _e.camara
	c.colocar_en_heroe()
	await get_tree().create_timer(0.8).timeout
	var lejos := c.global_position.distance_to(Juego.heroe.global_position)
	var alta: float = c.inclinacion
	Input.action_press("mirar_arriba")
	await get_tree().create_timer(1.6).timeout
	Input.action_release("mirar_arriba")
	_ver("la cámara baja al horizonte (%.2f a %.2f)" % [alta, c.inclinacion], c.inclinacion < 0.2)
	c._cae = 0.0
	Controles.invertir_vertical = true
	Input.action_press("mirar_arriba")
	await get_tree().create_timer(0.8).timeout
	Input.action_release("mirar_arriba")
	Controles.invertir_vertical = false
	_ver("invertida, sube (%.2f)" % c._cae, c._cae > 0.2)
	await _pulsa("b:13")
	_ver("centrar la devuelve", c._cae == 0.0 and c._zoom == 1.0)
	for v: float in [0.58, 0.336, 1.0]:
		await _pulsa("b:14")
		_ver("la cruceta acerca por pasos (%.2f)" % c._zoom, absf(c._zoom - v) < 0.01)
	await _pulsa("m:4")
	_ver("la rueda acerca", c._zoom < 0.9)
	await get_tree().create_timer(1.0).timeout
	_ver("y se nota (%.1f m a %.1f)" % [lejos, c.global_position.distance_to(Juego.heroe.global_position)], c.global_position.distance_to(Juego.heroe.global_position) < lejos)
	await _pulsa("m:5")
	_ver("y aleja", c._zoom > 0.99)
	c.colocar_en_heroe()


func _dialogo() -> void:
	for boton: String in ["k:70", "b:3"]:
		var v: Vecino = get_tree().get_nodes_in_group(&"vecinos").filter(func(x: Vecino) -> bool: return x.id != "" and x.visible)[0]
		v.paseo = 0.0
		Juego.heroe.colocar(Transform3D(Basis(), v.global_position + Vector3(0, 0.1, 1.2)))
		await _pasos(30)
		_ver("%s: hay con quién hablar" % boton, _e.hud.get_node("Juego/Hablar").visible)
		await _pulsa(boton)
		_ver("%s: se abre el diálogo" % boton, _e.hud.paneles.ocupado())
		if boton == "k:70":
			_ver("el nombre va en su etiqueta", _e.hud.paneles._etiqueta.visible and _e.hud.paneles._nombre.text != "")
			await get_tree().create_timer(1.0).timeout
			await _fotografiar("dialogo")
		for i in 60:
			if not _e.hud.paneles.ocupado():
				break
			await get_tree().create_timer(0.15).timeout
			await _pulsa(boton)
		await _pasos(20)
		_ver("%s: al terminar se cierra y no vuelve a empezar" % boton, not _e.hud.paneles.ocupado() and Juego.modo == Juego.Modo.JUGANDO)
		await get_tree().create_timer(0.3).timeout
		await _pulsa(boton)
		_ver("%s: se le puede volver a hablar" % boton, _e.hud.paneles.ocupado())
		_e.hud.paneles._cerrar()
		await get_tree().create_timer(0.3).timeout


func _controles() -> void:
	var p: PanelAjustes = _e.hud.ajustes
	await _pulsa("b:6")
	_ver("Start abre la pausa", _e.hud.pausa.visible)
	_e.hud._ver_ajustes()
	p._ver(1)
	await _pasos(3)
	_ver("no nombra lo que no se ha encontrado", not _textos(p).contains("Farol") and not _textos(p).contains("Dash"))
	await _cambia(p, &"atacar", true, "b:1")
	_ver("atacar pasa a B", Controles.botones(&"atacar", true) == ["b:1"])
	_ver("lo que estaba en B se queda con X", Controles.botones(&"esquivar", true) == ["b:2"])
	_ver("el teclado no cambia", Controles.nombre(&"atacar", false) == "J / Clic izquierdo")
	await _cambia(p, &"atacar", true, "a:5:1")
	_ver("vale un gatillo", Controles.botones(&"atacar", true) == ["a:5:1"] and Controles.botones(&"correr", true) == ["b:1"])
	await _cambia(p, &"saltar", false, "k:71")
	_ver("saltar pasa a G", Controles.nombre(&"saltar", false) == "G")
	await _cambia(p, &"mapa", false, Controles.ESC)
	_ver("Esc no cambia nada", Controles.nombre(&"mapa", false) == "M" and p.visible)
	await _cambia(p, &"pausa", false, "k:79")
	_ver("Esc sigue abriendo la pausa", Controles.botones(&"pausa", false) == [Controles.ESC, "k:79"])
	var todos := []
	for a: Array in Controles.ACCIONES:
		for c: String in Controles._todos(a[0]):
			_ver("%s solo hace una cosa" % c, not c in todos)
			todos.append(c)
		_ver("%s tiene botón" % a[0], (a[0] == &"alejar" or not Controles.botones(a[0], true).is_empty()) and not Controles.botones(a[0], false).is_empty())
	# como si se volviera a abrir el juego
	for a: StringName in Controles._fabrica:
		Controles._escribir(a, Controles._fabrica[a])
	Controles.leer()
	_ver("se guarda", Controles.botones(&"atacar", true) == ["a:5:1"] and Controles.nombre(&"saltar", false) == "G")
	Controles.de_fabrica()
	_ver("y se puede volver a lo de fábrica", Controles.botones(&"atacar", true) == ["b:2"] and Controles.nombre(&"saltar", false) == "Espacio")
	await _pulsa(Controles.ESC)
	_ver("Esc vuelve a la pausa", not p.visible and _e.hud.pausa.visible)
	await _pulsa(Controles.ESC)
	_ver("y otra vez, al juego", Juego.modo == Juego.Modo.JUGANDO)


func _cambia(p: PanelAjustes, accion: StringName, mando: bool, c: String) -> void:
	var b: Button = p._huecos().filter(func(x: Button) -> bool: return x.get_meta(&"hueco") == [accion, mando])[0]
	b.pressed.emit()
	await _pasos(2)
	await _pulsa(c)
	await get_tree().create_timer(0.35).timeout


func _sonido() -> void:
	Sonido.poner_nivel(&"Musica", 0.0)
	Sonido.poner_nivel(&"Efectos", 1.0)
	_ver("la barra a cero calla la música", AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Musica")))
	_ver("por encima de lo normal suena más", AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Efectos")) > 3.0)
	Sonido._niveles[&"Musica"] = 0.5
	Sonido._leer()
	_ver("el volumen se guarda", Sonido.nivel(&"Musica") == 0.0 and Sonido.nivel(&"Efectos") == 1.0)


## Con la tecla mantenida se da la vuelta entera sin topes ni saltos, y arriba en la pantalla es siempre lejos de la cámara.
func _giro() -> void:
	var e := Controles._evento("k:69")
	e.pressed = true
	Input.parse_input_event(e)
	var dado := 0.0
	var salto := 0.0
	var antes := Juego.giro
	for i in 2000:
		await get_tree().process_frame
		var d := angle_difference(antes, Juego.giro)
		dado += d
		salto = maxf(salto, absf(d))
		antes = Juego.giro
		if dado > TAU * 1.2:
			break
	e = Controles._evento("k:69")
	e.pressed = false
	Input.parse_input_event(e)
	_ver("la cámara da la vuelta entera (%.1f rad)" % dado, dado > TAU)
	_ver("sin saltos (%.2f)" % salto, salto < 0.6)
	await get_tree().create_timer(1.0).timeout
	await _pulsa("k:90")
	await get_tree().create_timer(1.5).timeout
	_ver("vuelve a su sitio", absf(angle_difference(Juego.giro, _e.camara.giro_inicial)) < 0.03)


## Mover una palanca se ve: la verja sube y la cámara la enseña. Movida, contesta que ya lo está.
func _palanca() -> void:
	get_viewport().disable_3d = true
	Juego.modo = Juego.Modo.LEYENDO
	Partida.marcar("susurro_cripta")
	_e._poner_zona(&"cripta")
	for caso: Array in [["osario", 22.8, -3.6], ["cripta", -2.0, 20.6]]:
		_e._colocar(Transform3D(Basis(), Juego.zona.punto(caso[1], caso[2]) + Vector3.UP * 0.1))
		_e.camara.colocar_en_heroe()
		Juego.modo = Juego.Modo.JUGANDO
		await get_tree().create_timer(0.4).timeout
		var verja: Pasos.Verja = get_tree().get_nodes_in_group(&"verjas").filter(func(v: Pasos.Verja) -> bool: return v.id == caso[0])[0]
		_ver(caso[0] + ": la palanca se puede mover", _e.hud.get_node("Juego/Hablar").visible and verja._s.collision_layer != 0)
		var cuantas := get_tree().get_nodes_in_group(&"verjas").filter(func(v: Pasos.Verja) -> bool: return v._s.collision_layer == 0).size()
		await _pulsa("k:70")
		_ver(caso[0] + ": abre su verja", verja._s.collision_layer == 0 and Partida.bandera("verja_" + caso[0]))
		_ver(caso[0] + ": y ninguna otra", get_tree().get_nodes_in_group(&"verjas").filter(func(v: Pasos.Verja) -> bool: return v._s.collision_layer == 0).size() == cuantas + 1)
		await get_tree().create_timer(1.6).timeout
		_ver(caso[0] + ": la cámara la enseña", _e.camara._foco.distance_to(verja.global_position) < 2.5)
		await _fotografiar("palanca_" + caso[0])
		await get_tree().create_timer(2.6).timeout
		_ver(caso[0] + ": y vuelve al héroe", _e.camara._foco.distance_to(Juego.heroe.global_position) < 2.5 and not verja._f.visible)
		await _pulsa("k:70")
		_ver(caso[0] + ": movida, contesta", _e.hud.mensaje.visible and _e.hud.mensaje.text.begins_with("Ya está movida"))
		await get_tree().create_timer(0.3).timeout


func _fotografiar(como: String) -> void:
	if _carpeta != "":
		get_viewport().disable_3d = false
		await _foto(como)
		get_viewport().disable_3d = true


func _imagenes() -> void:
	if _carpeta == "":
		return
	_e.hud.alternar_pausa()
	get_viewport().disable_3d = false
	await _foto("pausa")
	_e.hud._ver_ajustes()
	for i in PanelAjustes.PESTANAS.size():
		_e.hud.ajustes._ver(i)
		_e.hud.ajustes._fichas[i].grab_focus()
		await _foto("ajustes_%d" % i)
	_e.hud.ajustes.cerrar()


func _foto(como: String) -> void:
	await _pasos(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_carpeta.path_join(como + ".png"))


func _textos(n: Node) -> String:
	return " ".join(n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


func _pulsa(c: String) -> void:
	for abajo: bool in [true, false]:
		var e := Controles._evento(c)
		e.device = 0
		if e is InputEventJoypadMotion:
			e.axis_value = e.axis_value if abajo else 0.0
		else:
			e.pressed = abajo
		Input.parse_input_event(e)
		await _pasos(3)


func _ver(que: String, bien: bool) -> void:
	if not bien:
		_fallos += 1
	if not bien or not que.contains("solo hace") and not que.contains("tiene botón"):
		print("  bien  " if bien else "  MAL   ", que)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
