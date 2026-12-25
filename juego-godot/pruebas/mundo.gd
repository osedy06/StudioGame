extends Node
## Juega el mundo de principio a fin sin nadie a los mandos: partida nueva, hablar con todos, abrir todo, viajar,
## descansar, guardar y volver a abrir, caerse al agua, caer en combate y despertar en otra vida.
## Uso: godot --headless --path . res://pruebas/mundo.tscn        (con imágenes: xvfb-run -a godot ... -- <carpeta>)

var _fallos := 0
var _e: Node
var _carpeta := ""
var _n := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	if not a.is_empty():
		_carpeta = a[0]
		get_viewport().disable_3d = true
		Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_flujo%s.json" % ("_v" if _carpeta else "")
	if FileAccess.file_exists(Partida.ruta):
		DirAccess.remove_absolute(Partida.ruta)
	Partida.cargar()
	await _abrir()
	await _foto("portada")
	_ver("sin partida guardada al empezar", not Partida.hay())
	var p: Paneles = _e.hud.paneles
	_e.hud.empezar.emit()
	await _pasos(12)
	_ver("pregunta el nombre", p.ocupado())
	var campo: LineEdit = p.find_children("*", "LineEdit", true, false)[0]
	campo.text = "Prueba"
	await _foto("nombre")
	campo.text_submitted.emit("Prueba")
	await _pasos(12)
	_ver("pregunta cómo eres", not p.find_children("*", "PanelAspecto", true, false).is_empty())
	await _foto("aspecto")
	for b: Button in p.find_children("*", "Button", true, false):
		if b.text == "Seguir":
			b.pressed.emit()
			break
	await _pasos(12)
	await _foto("motivo")
	(_botones()[0] as Button).pressed.emit()
	await _segundos(2.0)
	_ver("empieza la partida nueva en Robleda", Juego.modo == Juego.Modo.JUGANDO and Partida.nombre == "Prueba" and _e.zona_actual == &"robleda" and Partida.hay())
	await _foto("inicio")
	await _usar_todo()
	p.abrir_mapa()
	await _pasos(12)
	await _foto("mapa_robleda")
	p._cerrar()
	p.abrir_cuaderno()
	await _pasos(12)
	await _foto("cuaderno")
	p._cerrar()
	p.clavar_pluma()
	await _pasos(12)
	p.find_children("*", "LineEdit", true, false)[0].text_submitted.emit("")
	await _pasos(3)
	_ver("la pluma se queda clavada", Partida.plumas.size() == 1 and Juego.modo == Juego.Modo.JUGANDO)
	# --- caminando hasta la salida del este
	Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(59, 6) + Vector3.UP * 0.1))
	await _andar_hasta(Vector2(1, 0), &"bosque")
	_ver("andando hacia el este se llega al bosque", _e.zona_actual == &"bosque" and Juego.modo == Juego.Modo.JUGANDO)
	await _segundos(1.0)
	await _foto("bosque")
	await _usar_todo()
	# --- caerse al río (sin criaturas cerca que también puedan pegar)
	for b in get_tree().get_nodes_in_group(&"criaturas"):
		b.queue_free()
	Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(60, 48) + Vector3.UP * 0.1))
	await _segundos(0.6)
	var c: int = Juego.heroe.corazones
	Juego.heroe.global_position = Vector3(70, 0.0, 55)
	await _segundos(2.0)
	_ver("del río se sale con un corazón menos (%d de %d)" % [Juego.heroe.corazones, c], Juego.heroe.global_position.y > -0.3 and Juego.heroe.corazones == c - 1 and Juego.modo == Juego.Modo.JUGANDO)
	await _sombra()
	await _bestia_del_claro()
	await _bajo_tierra()
	# --- guardar, cerrar y abrir
	Partida.materiales.hierro = 7
	_e.guardar()
	var lugar: Vector3 = _e._segura.origin
	await _abrir()
	Partida.cargar()
	_e.hud.empezar.emit()
	await _segundos(1.6)
	_ver("al volver a abrir sigue donde estaba", _e.zona_actual == &"mina" and Juego.heroe.global_position.distance_to(lugar) < 1.0 and Partida.materiales.hierro == 7 and Juego.modo == Juego.Modo.JUGANDO)
	# --- caer y despertar en otra vida
	Partida.aprender(&"bloquear")
	var vida := Partida.vida
	Juego.heroe.invulnerable = 0.0
	for i in 40:
		Juego.heroe.invulnerable = 0.0
		Juego.heroe.recibir_golpe(Juego.heroe.global_position + Vector3(1, 0, 0), 1.0)
		await _pasos(6)
		if not Juego.heroe.vivo:
			break
	await _segundos(3.0)
	_ver("al quedarse sin corazones termina la vida", Juego.modo == Juego.Modo.FIN)
	await _foto("caida")
	_e.hud.repetir.emit()
	await _segundos(2.5)
	_ver("despierta en otra vida con lo aprendido y sin los materiales", Partida.vida == vida + 1 and Partida.sabe(&"bloquear") and Partida.materiales.hierro == 0 and Juego.modo == Juego.Modo.JUGANDO and Juego.heroe.vivo)
	await _foto("otra_vida")
	printerr("MUNDO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## La bestia sin ojos: duerme, despierta con el ruido, los vecinos se esconden y vuelven, y al caer ya no reaparece.
func _bestia_del_claro() -> void:
	_e.viajar(&"robleda", &"bosque")
	await _segundos(1.4)
	_e.viajar(&"bosque", &"robleda")
	await _segundos(1.6)
	var b: Escucha = get_tree().get_nodes_in_group(&"criaturas").filter(func(n: Node) -> bool: return n is Escucha)[0]
	_ver("la bestia duerme en su claro", not b.despierta() and b.global_position.distance_to(Vector3(50, 4.8, 12)) < 0.5)
	b.despertar()
	await _segundos(2.0)
	var nico: Vecino = get_tree().get_nodes_in_group(&"vecinos").filter(func(v: Vecino) -> bool: return v.id == "nico")[0]
	_ver("al despertar, el pescador se esconde", not nico.visible)
	b.reponer()
	await _segundos(0.3)
	_ver("si se vuelve a dormir, el pescador sale", nico.visible)
	b.despertar()
	b.estado = Escucha.Estado.ATURDIDA
	b.vida = 0.1
	b.recibir_espada(5.0, b.global_position + Vector3(0, 0, 1))
	await _segundos(3.0)
	_ver("al vencerla queda apuntado y el juego sigue", Partida.bandera("bestia_claro") and Juego.modo == Juego.Modo.JUGANDO and nico.visible)
	_e.viajar(&"robleda", &"bosque")
	await _segundos(1.4)
	_e.viajar(&"bosque", &"robleda")
	await _segundos(1.6)
	var esta := func() -> bool: return get_tree().get_nodes_in_group(&"criaturas").any(func(n: Node) -> bool: return n is Escucha and not n.is_queued_for_deletion())
	_ver("vencida, ya no vuelve", not esta.call())
	var voz := get_tree().get_nodes_in_group(&"interactivos").filter(func(n: Node) -> bool: return n is VozDeHueso)
	_ver("lo que dejó sigue esperando en la guarida", voz.size() == 1)
	if voz.size() == 1:
		voz[0].usar()
		await _segundos(0.3)
		_ver("y enseña el segundo salto", Partida.sabe(&"doble"))
		Juego.modo = Juego.Modo.JUGANDO
	var campanas := get_tree().get_nodes_in_group(&"campanas")
	for i in 3:
		campanas[i].sonar()
	await _segundos(0.2)
	_ver("tres campanas no la llaman", not esta.call())
	campanas[3].sonar()
	await _segundos(0.4)
	_ver("las cuatro, sí", esta.call())
	for c: Node in get_tree().get_nodes_in_group(&"criaturas"):
		if c is Escucha:
			_ver("y viene furiosa", c.furia >= 2.0 and c.despierta())
			c.estado = Escucha.Estado.ATURDIDA
			c.vida = 0.1
			c.recibir_espada(5.0, c.global_position + Vector3(0, 0, 1))
	await _segundos(2.5)
	_ver("al volver a caer, el juego sigue y no deja otra", Juego.modo == Juego.Modo.JUGANDO and not get_tree().get_nodes_in_group(&"interactivos").any(func(n: Node) -> bool: return n is VozDeHueso and not n.is_queued_for_deletion()))


## La sombra del hueco: enseña desde las dos orillas, y lo aprendido basta para cruzar en los dos sentidos.
func _sombra() -> void:
	var h := Juego.heroe
	for lado: Array in [[105.0, 1.0, "oeste"], [108.8, -1.0, "este"]]:
		Partida.habilidades.erase("dash")
		_poner(lado[0], 28)
		h.rumbo = 0.0
		await _segundos(4.0)
		_ver("mirando a otro lado, la sombra no enseña (%s)" % lado[2], not Partida.sabe(&"dash"))
		h.rumbo = lado[1] * PI / 2
		await _segundos(1.6)
		_ver("imitándola se aprende (%s)" % lado[2], Partida.sabe(&"dash"))
		await _cerrar_charla()
		await _segundos(0.3)
		_poner(105.4 if lado[1] > 0.0 else 108.6, 28)
		h.rumbo = lado[1] * PI / 2
		await _segundos(0.3)
		h.control = {"mueve": Vector2(lado[1], 0).rotated(Juego.giro), "golpe": false, "esquiva": true}
		await _segundos(0.45)
		h.control = {}
		await _segundos(0.8)
		var llega := h.global_position.x > 107.9 if lado[1] > 0.0 else h.global_position.x < 106.1
		_ver("con lo aprendido se cruza (%s, x %.1f)" % [lado[2], h.global_position.x], llega and h.global_position.y > 2.0)
	Partida.habilidades.erase("dash")


## La sala del Espejo: con farol se abre, la verja cae al entrar y se levanta al acabar.
func _caballero() -> void:
	var v: Pasos.Verja = Juego.zona._verja_espejo
	_ver("con farol, la sala del Espejo se abre", v._s.collision_layer == 0)
	Juego.zona._caballero = Juego.zona.criatura(Caballero, 78, -4)   # la prueba había quitado a las criaturas
	var c: Caballero = Juego.zona._caballero
	c.derrotada.connect(func(_c: Criatura) -> void: Partida.marcar("caballero_mina"))
	await _segundos(0.3)
	_poner(78, 5)
	await _segundos(0.4)
	_ver("en la puerta aún duerme", not c.despierta())
	_poner(78, 1.5)
	await _segundos(0.8)
	_ver("al entrar despierta y cae la verja", c.despierta() and v._s.collision_layer != 0)
	for i in 3:
		Juego.heroe.curar(99)
		c._caer_en(c.grietas[i])
		await _segundos(0.5)
	_ver("a la tercera caída no se rinde: queda el duelo", c.ultima and c.estado != Caballero.Estado.DERROTADO)
	for i in c.ajustes.ultima_golpes: # el duelo entero lo prueba duelo.tscn
		Juego.heroe.curar(99)
		c._herir()
	for i in 120: # se despide
		await _segundos(0.1)
		if _e.hud.paneles.ocupado():
			break
	_ver("el Caballero se despide", _e.hud.paneles.ocupado())
	await _cerrar_charla()
	await _segundos(0.3)
	_ver("al vencerlo se abre, queda apuntado y el juego sigue", v._s.collision_layer == 0 and Partida.bandera("caballero_mina") and Juego.modo == Juego.Modo.JUGANDO)


## La sala de la Reina: se entra, la verja cae al despertar ella y se levanta al acabar.
func _reina() -> void:
	var r: Reina = get_tree().get_nodes_in_group(&"criaturas").filter(func(n: Node) -> bool: return n is Reina)[0]
	var v: Pasos.Verja = Juego.zona._verja_reina
	_ver("la sala de la Reina está abierta y ella duerme", not r.despierta() and v._s.collision_layer == 0)
	_poner(0, -13)
	r.despertar()
	await _segundos(0.6)
	_ver("al despertar cae la verja", v._s.collision_layer != 0 and v._f.visible)
	r.reponer()
	await _segundos(0.3)
	_ver("si se duerme otra vez, la verja se abre", v._s.collision_layer == 0)
	r.despertar()
	await _segundos(0.6)
	for c: String in Mundo.actual.orden_reina:
		for p in r.pebeteros:
			if p.clase == c:
				r._se_apaga(p)
	for i in 100: # se despide
		await _segundos(0.1)
		if _e.hud.paneles.ocupado():
			break
	_ver("se despide", _e.hud.paneles.ocupado())
	await _cerrar_charla()
	await _segundos(0.3)
	_ver("al vencerla se abre, queda apuntado y el juego sigue", v._s.collision_layer == 0 and Partida.bandera("reina_cripta") and Juego.modo == Juego.Modo.JUGANDO)


## Anda en una dirección hasta cambiar de zona (o hasta que pasa demasiado tiempo). No depende de lo ocupado que esté el ordenador.
func _andar_hasta(hacia: Vector2, zona: StringName) -> void:
	Juego.heroe.control = {"mueve": hacia, "golpe": false, "esquiva": false}
	for i in 100:
		await _segundos(0.1)
		if _e.zona_actual == zona:
			break
	Juego.heroe.control = {}
	for i in 50:
		await _segundos(0.1)
		if Juego.modo == Juego.Modo.JUGANDO and not _e._cambiando:
			break


func _poner(x: float, z: float) -> void:
	Juego.heroe.curar(99)
	Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(x, z) + Vector3.UP * 0.1))


func _buscar(que: String) -> Node:
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n.get("id") == que or n.accion == que:
			return n
	return null


func _cerrar_charla() -> void:
	for i in 60:
		if not _e.hud.paneles.ocupado():
			return
		_e.hud.paneles._pasar()
		await _pasos(3)


## La cripta, la mina, el farol, los suelos que no están y los pasos que unen todo.
func _bajo_tierra() -> void:
	_e.viajar(&"cementerio", &"ataud")
	await _segundos(1.4)
	var verja: Pasos.Verja = get_tree().get_nodes_in_group(&"verjas")[0]
	_ver("la verja de la cripta empieza cerrada", verja._s.collision_layer != 0)
	_buscar("Mirar dentro del ataúd").usar()
	await _segundos(1.4)
	_ver("por el ataúd se baja a la cripta", _e.zona_actual == &"cripta")
	await _foto("osario")
	await _usar_todo()
	for b in get_tree().get_nodes_in_group(&"criaturas"):
		b.queue_free()
	_ver("las palancas dejan las dos verjas abiertas", Partida.bandera("verja_cripta") and Partida.bandera("verja_osario"))
	_poner(0, 24)
	await _andar_hasta(Vector2(0, 1), &"cementerio")
	_ver("por la verja abierta se sale al cementerio", _e.zona_actual == &"cementerio")
	_poner(-28.5, 25.4)
	await _segundos(0.6)
	await _andar_hasta(Vector2(0, -1), &"cripta")
	_ver("y por ella se vuelve a entrar", _e.zona_actual == &"cripta")
	await _reina()
	# sin farol no se sube al pozo
	_buscar("Subir por la escalera").usar()
	await _pasos(3)
	_ver("sin farol no se sube por el pozo", _e.zona_actual == &"cripta" and _e.hud.paneles.ocupado())
	await _cerrar_charla()
	_poner(30.6, -4.5)
	await _segundos(0.6)
	await _andar_hasta(Vector2(1, 0), &"mina")
	_ver("la cripta lleva a la mina", _e.zona_actual == &"mina")
	_ver("saliendo por la derecha se aparece por la izquierda", Juego.heroe.global_position.x < Juego.zona.limites.position.x + 12.0)
	for b in get_tree().get_nodes_in_group(&"criaturas"):
		b.queue_free()
	_poner(57, 17.5)
	await _segundos(1.8)
	_ver("quien pisa donde no hay suelo cae a la sima", Juego.heroe.global_position.distance_to(Juego.zona.entradas[&"sima"].origin) < 1.5 and Juego.modo == Juego.Modo.JUGANDO)
	_ver("sin farol, la sala del Espejo está cerrada", Juego.zona._verja_espejo._s.collision_layer != 0)
	_buscar("farol").usar()
	await _cerrar_charla()
	await _segundos(0.6)
	_poner(55.2, 19.2)
	await _segundos(0.5)
	_ver("el farol se enciende", Farol.fuerza > 0.9 and Farol.alumbra(Juego.zona.punto(57, 17.5)) > 0.5)
	await _foto("suelos_con_farol")
	await _caballero()
	_e.viajar(&"cripta", &"mina")
	await _segundos(1.4)
	_ver("de la mina se llega por la derecha", Juego.heroe.global_position.x > Juego.zona.limites.end.x - 12.0)
	_buscar("Subir por la escalera").usar()
	await _segundos(1.4)
	_ver("con farol se sale por el pozo", _e.zona_actual == &"robleda")
	_poner(-41.5, 11.0)
	await _segundos(0.5)
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if v.id == "capa":
			v.hablar()
	await _pasos(3)
	await _cerrar_charla()
	_ver("el encapuchado, con luz, da la llave", Partida.materiales.llave == 1)
	_e.viajar(&"bosque", &"mina")
	await _segundos(1.4)
	for m: EstructuraRompible in get_tree().get_nodes_in_group(&"reponibles").filter(func(n: Node) -> bool: return n is EstructuraRompible):
		if m.global_position.distance_to(Vector3(118, 4.8, 11)) < 3.0:
			for i in 12:
				m.romper_en(m.global_position + Vector3(i * 0.5 - 2.7, 0.6, 0), 1.2, Vector3(0, 0, -3))
	await _andar_hasta(Vector2(0, -1), &"mina")
	_ver("rompiendo el derrumbe se entra a la mina", _e.zona_actual == &"mina")
	await _usar_todo()


func _abrir() -> void:
	get_tree().paused = false
	if _e:
		_e.free()
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(10)


## Se acerca a cada cosa que se puede tocar, la usa, lee todo y cierra. Nada debe dejar el juego parado.
func _usar_todo() -> void:
	var usados := 0
	var vistos := {}
	for i in 80:
		var x: Interactivo = null
		for n in get_tree().get_nodes_in_group(&"interactivos"):
			if not vistos.has(_nombre(n)) and not n is Cosas.Escala and not n is Pasos.Bajada:
				x = n
				break
		if not x:
			break
		var que := _nombre(x)
		vistos[que] = true
		Juego.heroe.curar(99)
		Juego.heroe.invulnerable = 5.0
		Juego.heroe.colocar(Transform3D(Basis(), x.global_position + Vector3(0, 0.2, 1.1)))
		await _pasos(2)
		if not x.disponible(Juego.heroe):
			continue
		if OS.has_environment("CUENTA"):
			printerr("   ", que)
		x.usar()
		usados += 1
		await _pasos(2)
		if usados in [1, 4]:
			_e.hud.paneles._letras = 9999.0
			await _pasos(2)
			await _foto("charla")
		var vueltas := 0
		while (Juego.modo != Juego.Modo.JUGANDO or _e.hud.paneles.ocupado()) and vueltas < 120:
			vueltas += 1
			var p: Paneles = _e.hud.paneles
			if p._dialogo.visible:
				p._pasar()
			elif p.ocupado():
				if vueltas < 40 and vueltas % 7 == 3:
					await _foto("menu")
				var b := _botones()
				(b[-1] as Button).pressed.emit()
			await _pasos(4)
		if vueltas >= 120:
			_ver("se queda parado con " + que, false)
			return
	_ver("%s: %d cosas usadas de %d sin quedarse parado" % [Juego.zona.nombre, usados, vistos.size()], usados > 5)


## Al descansar la zona se vuelve a crear: las cosas se reconocen por lo que son y dónde están.
func _nombre(x: Node) -> String:
	return "%s %s %s" % [x.get_script().get_global_name(), x.position.round(), str(x.get("id"))]


func _botones() -> Array:
	return _e.hud.paneles._abierto.find_children("*", "Button", true, false)


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	if not bien:
		_fallos += 1


func _foto(como: String) -> void:
	if _carpeta == "":
		return
	get_viewport().disable_3d = false
	await _pasos(3)
	await RenderingServer.frame_post_draw
	_n += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_carpeta, _n, como])
	get_viewport().disable_3d = true


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
