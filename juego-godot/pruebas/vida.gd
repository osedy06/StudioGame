extends Node
## Prueba la memoria de los vecinos: no se repiten, se enteran, recuerdan, preguntan y todo se guarda.
## Uso: godot --headless --path . res://pruebas/vida.tscn        (con "-- lee", imprime charlas de ejemplo)

var _fallos := 0
var _e: Node
var _lee := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_lee = "lee" in OS.get_cmdline_user_args()
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_vida.json"
	Partida.nueva("Prueba", 3)
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(3)
	_e._poner_zona(&"robleda")
	_e._colocar(Juego.zona.entradas[&"inicio"])
	Juego.modo = Juego.Modo.JUGANDO
	await _pasos(5)
	_textos()
	var m := Mundo.actual
	# la primera vez, todo; la pista queda en el cuaderno
	var uno := _habla("marta")
	_ver("la primera charla trae la pista", m.pista_reina.marta in uno)
	_ver("y la pista va al cuaderno", Partida.notas.any(func(n: Dictionary) -> bool: return n.texto == m.pista_reina.marta))
	var dos := _habla("marta")
	_ver("la segunda no repite la bienvenida", uno[0] not in dos)
	_ver("pero vuelve a dar la pista si no hay nada nuevo", m.pista_reina.marta in dos)
	_ver("la charla no llena el cuaderno", not Partida.notas.any(func(n: Dictionary) -> bool: return n.texto in Charlas.FONDO.marta))
	# noticias: el testigo antes que los demás
	for q: String in ["tobias", "rosa"]:
		_habla(q)
	Partida.marcar("bestia_plaza")
	Memoria.enterarse()
	var n: Dictionary = Charlas.NOTICIAS.bestia_plaza
	_ver("quien lo vio lo sabe enseguida", n.tobias in _habla("tobias"))
	_ver("a Rosa aún no le ha llegado", n.rosa not in _habla("rosa"))
	Partida.tiempo += 200.0
	_ver("al rato sí, y lo cuenta a su manera", n.rosa in _habla("rosa"))
	_ver("y no lo cuenta dos veces", n.rosa not in _habla("rosa"))
	# costumbres
	Memoria.apuntar("tomas", "espada")
	_ver("se acuerda de la espada", Charlas.NOTAN.espada.tomas in _habla("tomas"))
	_ver("y no guarda rencor", Charlas.NOTAN.espada.tomas not in _habla("tomas"))
	Juego.heroe.corazones = 1
	_ver("ve que vas herido", Charlas.NOTAN.herido.ines in _habla("ines", false))
	Juego.heroe.corazones = 6
	Partida.traje = "guarda"
	Partida.tiempo += 100
	_ver("se fija en la ropa", Charlas.NOTAN.traje_guarda.tomas in _habla("tomas"))
	Partida.traje = "viaje"
	for i in 6:
		_habla("bruno")
	Partida.tiempo += 100
	var celos := false
	for i in 4:
		celos = celos or _habla("lia").has(Aspecto.concordar(Charlas.NOTAN.favorito.lia % "Bruno"))
	_ver("Lía nota con quién hablas más", celos)
	# la pregunta y su eco
	Partida.materiales.moneda = 0
	var p: Paneles = _e.hud.paneles
	var q: Dictionary = Charlas.PREGUNTAS.marta
	var pregunto := false
	for i in 6:
		_vecino("marta").hablar()
		_hasta_menu(p)
		if p.ocupado():
			pregunto = true
			break
	_ver("con confianza, Marta pregunta algo", pregunto)
	if pregunto:
		await _pasos(12)
		var b: Array = p.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == q.opciones[1])
		_ver("salen sus respuestas", b.size() == 1)
		b[0].pressed.emit()
		await _pasos(2)
		_ver("y responde a lo que dijiste", p._paginas[0] == q.contesta[1])
		_cierra(p)
		Partida.tiempo += 200
		var eco := false
		for i in 4:
			eco = eco or q.cuenta.tobias[1] in _habla("tobias")
		_ver("Tobías se ha enterado de lo que contestaste", eco)
	# se guarda y se olvida al caer
	Partida.guardar()
	var veces: int = Memoria.de("marta").veces
	Partida.vecinos = {}
	Partida.cargar()
	_ver("se guarda con la partida", int(Memoria.de("marta").veces) == veces and Partida.vecinos.respuestas.has("marta"))
	_habla("marta")
	Partida.vida += 1
	_ver("en otra vida nadie se acuerda", int(Memoria.de("marta").veces) == 0)
	_ver("y Marta vuelve a presentarse", "¿Nos conocemos?" in "".join(_habla("marta")))
	# al pasar cerca
	var v := _vecino("tomas")
	v.paseo = 0.0
	v._calla = 0.0
	Juego.heroe.colocar(Transform3D(Basis(), v.global_position + Vector3(0, 0.1, 1.6)))
	Juego.modo = Juego.Modo.JUGANDO
	await _pasos(6)
	_ver("al pasar cerca, saluda", v._globo != null and v._globo_t > 0.0)
	v._globo_t = 0.0
	Memoria.de("tomas").erase("espada")
	Juego.heroe.empieza_golpe.emit()
	_ver("si sacas la espada a su lado, se asusta", v._globo_t > 0.0 and Memoria.de("tomas").get("espada", false))
	if _lee:
		_leer()
	print("VIDA: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Todos los textos caben en la tarjeta y cada vecino tiene de qué hablar.
func _textos() -> void:
	var t: TarjetaDialogo = _e.hud.paneles._dialogo
	t.presentar("Marta, la tabernera", load("res://arte/retratos/marta.png"))
	var largos := []
	var mira := func(s: String) -> void:
		t.escribir(s)
		if t.texto.get_line_count() * t.texto.get_line_height() > 158:
			largos.append(s)
	var todos := [Charlas.SALUDOS, Charlas.PESADO, Charlas.FONDO, Charlas.NOTICIAS, Charlas.NOTAN, Charlas.PREGUNTAS]
	while not todos.is_empty():
		var x: Variant = todos.pop_back()
		if x is String:
			mira.call(x)
		elif x is Dictionary:
			todos.append_array(x.values())
		elif x is Array:
			todos.append_array(x)
	for i in 40:
		var m := Mundo.crear(i)
		for s: String in m.pista_reina.values() + m.pista_campana.values():
			mira.call(s)
	Mundo.crear(Partida.vida)
	var fuente := FileAccess.get_file_as_string("res://codigo/mundo/dialogos.gd") + FileAccess.get_file_as_string("res://codigo/asaltos/voces.gd")
	var busca := RegEx.create_from_string("\"([^\"\\n]{60,})\"")
	for r in busca.search_all(fuente):
		mira.call(r.get_string(1))
	t.visible = false
	for s: String in largos:
		print("   no cabe: ", s)
	_ver("todo cabe en la tarjeta", largos.is_empty())
	var tj := TarjetaDialogo.new()
	add_child(tj)
	tj.presentar("", null) # el cuadro sin cara es más ancho: el siguiente no puede heredar su medida
	tj.presentar("Marta, la tabernera", load("res://arte/retratos/marta.png"))
	tj.escribir("palabra ".repeat(40))
	_ver("tras un letrero, el texto no se sale del cuadro", tj.texto.position.x + tj.texto.size.x <= TarjetaDialogo.CUADRO.end.x - 50)
	tj.queue_free()
	var faltan := Charlas.SALUDOS.keys().filter(func(id: String) -> bool: return not (Charlas.FONDO.has(id) and Charlas.PESADO.has(id) and Charlas.AL_PASAR.has(id) and ResourceLoader.exists("res://arte/retratos/%s.png" % id)))
	_ver("nadie se queda sin palabras ni sin retrato", faltan.is_empty())


func _leer() -> void:
	Partida.vida += 1
	for id: String in ["marta", "bruno", "lia", "rosa", "tomas"]:
		print("\n== ", id)
		for i in 5:
			print("  ", i + 1, ". ", " | ".join(_habla(id)))
			Partida.tiempo += 90


func _vecino(id: String) -> Vecino:
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if v.id == id and not v.is_queued_for_deletion():
			return v
	return null


## Habla y devuelve lo dicho. Quien no está en esta zona habla igual, para no viajar.
func _habla(id: String, _x := true) -> PackedStringArray:
	var p: Paneles = _e.hud.paneles
	var v := _vecino(id)
	if v:
		v.hablar()
	else:
		var suelto := Vecino.new()
		suelto.id = id
		suelto.nombre = id
		suelto.modelo = id
		add_child(suelto)
		suelto.hablar()
		suelto.queue_free()
	var s := p._paginas.duplicate()
	_cierra(p)
	return s


func _cierra(p: Paneles) -> void:
	p._al_acabar = Callable()
	p._cerrar()


func _hasta_menu(p: Paneles) -> void:
	for i in 40:
		if not p.en_dialogo():
			return
		p._letras = 9999.0
		p._pasar()


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien  " if bien else "FALLO ", que)
	if not bien:
		_fallos += 1
