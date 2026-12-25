extends Node
## Recorre todas las conversaciones y encargos del Ladrón con los botones de verdad. Aviso: aquí se ven las soluciones. Uso:
## godot --headless --audio-driver Dummy --fixed-fps 60 --path juego-godot res://pruebas/trato_ladron.tscn
## Con la variable FOTOS=<carpeta> (y sin --headless) guarda imágenes del encuentro.

var _e: Node
var _fallos := 0
var _fotos := OS.get_environment("FOTOS")


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Partida.ruta = "user://partida_trato_%s.json" % OS.get_process_id()
	Sonido.silencio = true
	Calidad.automatico = false
	get_viewport().disable_3d = true
	Partida.nueva("Prueba", 0)
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(5)
	if _fotos:
		await _imagenes()
		get_tree().quit()
		return

	# --- primera vez: se acerca como un jefe, y habla
	var l := await _empezar()
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(56, 97) + Vector3.UP * 0.1))
	await _pasos(20)
	_ver("al acercarse saca las armas", l.estado == Ladron.Estado.ASOMA)
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(56, 93) + Vector3.UP * 0.1))
	await _pasos(80)
	_ver("y en vez de pelear, habla", Juego.modo == Juego.Modo.LEYENDO and not l.despierta())
	await _charla()
	_ver("ofrece qué contestar", _textos().size() == 4)
	await _pulsa("Me voy")
	_ver("se puede ir sin más", Juego.modo == Juego.Modo.JUGANDO and Partida.bandera("ladron_visto") and not l.despierta())

	# --- robarle a Rosa
	TratoLadron.hablar(l)
	await _charla()
	await _pulsa("¿Qué trato?")
	await _charla()
	await _pulsa("Me lo pienso")
	Partida.hora = 0.3
	_e._poner_zona(&"robleda")
	await _pasos(10)
	var b := _busca(TratoLadron.Balanza) as TratoLadron.Balanza
	_ver("la balanza se puede tocar", _al_lado(b))
	b.usar()
	await _charla()
	_ver("con Rosa delante no deja", not Partida.bandera("balanza"))
	Partida.hora = 0.7
	await _pasos(5)
	b.usar()
	await _charla()
	_ver("de noche sí", Partida.bandera("balanza"))
	b.usar()
	await _charla()
	_ver("y se puede devolver", Partida.bandera("balanza_vuelta") and not Partida.bandera("balanza"))
	_ver("la devuelta no se roba dos veces", not b.disponible(Juego.heroe))
	l = await _bosque()
	var antes := Partida.corazones_extra
	TratoLadron.hablar(l)
	await _charla()
	_ver("devolverla le gana", Partida.bandera("ladron_amigo") and Partida.corazones_extra == antes + 1)
	Partida.materiales.hierro = 3
	Partida.materiales.cristal = 0
	TratoLadron.hablar(l)
	await _charla()
	await _pulsa("3 de hierro por 1 de cristal")
	_ver("cambia cosas", Partida.materiales.hierro == 0 and Partida.materiales.cristal == 1)

	# --- dársela
	l = await _empezar(["ladron_visto", "ladron_pide", "balanza"])
	TratoLadron.hablar(l)
	await _pulsa("Dársela")
	await _charla()
	_ver("dársela paga", Partida.bandera("balanza_dada") and Partida.bandera("ladron_socio") and Partida.materiales.plata == 2 and Partida.corazones_extra == 0)
	Partida.guardar()
	Partida.cargar()
	_ver("queda guardado", Partida.bandera("balanza_dada") and Partida.materiales.plata == 2)

	# --- el cascabel
	await _empezar(["ladron_visto", "ladron_pide"])
	_e._poner_zona(&"cementerio")
	await _pasos(10)
	var c := _busca(TratoLadron.Cascabel) as TratoLadron.Cascabel
	_ver("el cascabel está y se puede coger", c.visible and _al_lado(c))
	c.usar()
	await _charla()
	await _pasos(3)
	_ver("al cogerlo desaparece", Partida.bandera("cascabel") and not c.visible)
	l = await _bosque()
	TratoLadron.hablar(l)
	await _charla()
	_ver("devolvérselo da un corazón", Partida.bandera("ladron_amigo") and Partida.corazones_extra == 1)

	# --- convencerlo, veinte veces para que salgan todos los robos
	var vistos := {}
	for n in 20:
		l = await _empezar(["ladron_visto"])
		Juego.azar.seed = n * 7919
		TratoLadron._enfadado = -1
		TratoLadron.hablar(l)
		await _charla()
		await _pulsa("No tienes por qué")
		await _charla()
		var que := TratoLadron._prestado
		vistos[que] = true
		if (que == "espada") != Juego.heroe.desarmado:
			_ver("lo que quita se ve", false)
		if n == 0: # cerrar el menú a media pregunta no te deja sin nada
			_e.hud.paneles._cerrar()
			await _pasos(60)
			_ver("si se cierra a medias, lo devuelve", TratoLadron._prestado == "" and not Juego.heroe.desarmado)
			continue
		await _pulsa({"espada": "La espada", "sombra": "La sombra", "": "Nada"}[que] if n != 1 else "Un corazón")
		if n == 1:
			await _charla()
			_ver("fallar no quita nada y hoy ya no escucha", TratoLadron._enfadado == Partida.vida and not Juego.heroe.desarmado and not Partida.bandera("ladron_amigo"))
			continue
		await _charla()
		await _pulsa("Nadie")
		await _charla()
		await _pulsa("Porque nadie más")
		await _charla()
		if not Partida.bandera("ladron_amigo") or Partida.corazones_extra != 1 or Juego.heroe.desarmado:
			_ver("acertar las tres lo convence (%d)" % n, false)
	_ver("quita espada, sombra o nada", vistos.size() == 3)

	# --- pelear, ganar, y lo que queda
	l = await _empezar()
	l.recibir_espada(1.0, Juego.heroe.global_position)
	_ver("te coge la espada", Juego.heroe.desarmado and l.despierta() and Partida.bandera("ladron_pego"))
	_e._poner_zona(&"robleda")
	await _pasos(10)
	_ver("irse a otra zona lo devuelve", not Juego.heroe.desarmado and Partida.robado.is_empty())
	l = await _bosque()
	l.caidas = l.ajustes.caidas - 1
	l.recibir_espada(1.0, Juego.heroe.global_position)
	l._caer()
	await _pasos(420)
	_ver("vencido, habla", Juego.modo == Juego.Modo.LEYENDO)
	await _charla()
	await _pasos(120)
	_ver("y se va para siempre", Partida.bandera("ladron_vencido") and not is_instance_valid(l) and not Juego.heroe.desarmado)
	l = await _bosque()
	_ver("no vuelve", l == null and Juego.zona.puntos.has("trastos"))
	print("Fallos: %d" % _fallos)
	get_tree().quit(_fallos)


func _empezar(banderas := []) -> Ladron:
	Partida.nueva("Prueba", 0)
	Juego.heroe.reponer()
	for b: String in banderas:
		Partida.marcar(b)
	return await _bosque()


func _bosque() -> Ladron:
	Juego.modo = Juego.Modo.JUGANDO
	Partida.hora = 0.3
	_e._poner_zona(&"bosque")
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(56, 93) + Vector3.UP * 0.1) if not Partida.banderas.is_empty() else Transform3D(Basis(), Juego.zona.punto(56, 70)))
	await _pasos(6)
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		if c is Ladron and not c.is_queued_for_deletion():
			return c
	return null


func _busca(clase: Variant) -> Node:
	for n in Juego.zona.find_children("*", "Node3D", true, false):
		if is_instance_of(n, clase):
			return n
	return null


## ¿Puede el héroe usarlo de pie en algún sitio de alrededor?
func _al_lado(n: Interactivo) -> bool:
	var p := n.global_position
	Juego.heroe.global_position = Vector3(p.x, Juego.suelo_en(p.x, p.z + 1.1), p.z + 1.1)
	return n.disponible(Juego.heroe)


## Pasa páginas hasta que se acabe lo que está diciendo.
func _charla() -> void:
	await _pasos(2)
	var p: Node = _e.hud.paneles
	for i in 60:
		if p._abierto == null or p._abierto != p._dialogo:
			break
		p._pasar()
		await _pasos(1)
	await _pasos(2)


func _textos() -> Array:
	var p: Node = _e.hud.paneles
	return p._abierto.find_children("*", "Button", true, false) if p._abierto else []


func _pulsa(empieza: String) -> void:
	await _pasos(2)
	for b: Button in _textos():
		if b.text.begins_with(empieza):
			b.pressed.emit()
			await _pasos(2)
			return
	_ver("hay un botón «%s»" % empieza, false)


func _ver(que: String, bien: bool) -> void:
	print("  %s %s" % ["bien " if bien else "FALLO", que])
	_fallos += int(not bien)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# ---- Imágenes -----------------------------------------------------------------------------------------------

func _imagenes() -> void:
	var l := await _empezar()
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(56, 83.4) + Vector3.UP * 0.1))
	_e.camara.colocar_en_heroe()
	await _pasos(20)
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(56, 84.6) + Vector3.UP * 0.1))
	await _pasos(110)
	await _foto("1-parece-un-jefe")
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(56, 93) + Vector3.UP * 0.1))
	await _pasos(120)
	_e.hud.paneles._pasar()
	await _foto("2-habla")
	await _charla()
	await _foto("3-que-le-dices")
	_e.hud.paneles._cerrar()
	Partida.marcar("ladron_pide")
	_e._poner_zona(&"robleda")
	Partida.hora = 0.3
	_al_lado(_busca(TratoLadron.Balanza))
	Juego.heroe.global_position += Vector3(1.6, 0, -0.2)
	_e.camara.colocar_en_heroe()
	await _pasos(40)
	await _foto("4-balanza")
	_e._poner_zona(&"cementerio")
	_al_lado(_busca(TratoLadron.Cascabel))
	Juego.heroe.global_position += Vector3(1.0, 0, -0.6)
	_e.camara.colocar_en_heroe()
	await _pasos(40)
	await _foto("5-cascabel")


func _foto(como: String) -> void:
	get_viewport().disable_3d = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_fotos, como], 0.92)
	get_viewport().disable_3d = true
