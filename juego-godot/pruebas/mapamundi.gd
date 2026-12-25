extends Node
## El mapa del mundo: las regiones casan con las salidas de verdad, no se pisan, se acerca y se aleja, y lo no pisado no se nombra.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/mapamundi.tscn
## Con pantalla, además guarda imágenes: -- <carpeta>

var _fallos := 0
var _e: Node
var _fotos := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_fotos = a[0] if not a.is_empty() else ""
	Sonido.silencio = true
	Calidad.automatico = false
	get_viewport().disable_3d = true
	Partida.ruta = "user://partida_mapamundi.json"
	Partida.nueva("Prueba", 0)
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _cuadros(3)
	Juego.en_mundo = true
	_e.hud.portada.visible = false
	var salidas := {}
	for z: StringName in _e.ZONAS:
		if String(z).begins_with("posada"):
			continue
		_e._poner_zona(z)
		_ver("%s tiene sitio en el mundo" % z, MapaDibujado.ORIGEN.has(String(z)))
		salidas[String(z)] = Juego.zona.entradas.duplicate()
		var m: ZonaMapa = Juego.zona
		for n in m._visto.size():
			m._visto[n] = 50
		m.guardar_mapa()
	for c: Array in MapaDibujado.CAMINOS:
		var ida: Vector3 = salidas[c[0]][StringName(c[2])].origin
		var vuelta: Vector3 = salidas[c[2]][StringName(c[0])].origin
		_ver("el camino de %s a %s sale de sus puertas" % [c[0], c[2]], Vector2(ida.x, ida.z).distance_to(c[1]) < 9.0 and Vector2(vuelta.x, vuelta.z).distance_to(c[3]) < 9.0)
	var arriba := MapaDibujado.ORIGEN.keys().filter(func(z: String) -> bool: return z not in MapaDibujado.HONDAS)
	for i in arriba.size():
		_ver("%s cabe en el pergamino" % arriba[i], Rect2(Vector2.ZERO, MapaDibujado._papel()).encloses(MapaDibujado._sitio_de(arriba[i])))
		for j in i:
			_ver("%s y %s no se pisan" % [arriba[i], arriba[j]], not MapaDibujado._sitio_de(arriba[i]).intersects(MapaDibujado._sitio_de(arriba[j])))
	var todos := Partida.mapas.duplicate()
	await _abrir(todos, ["robleda", "bosque"], "robleda", true)
	var m: MapaDibujado = _e.hud.paneles._mapa
	_ver("abre en la región donde está", m.zonas[m._i] == "robleda" and m.titulo.text == "Robleda")
	_ver("enseña el avance de la región", m.avance.value == Avance.ciento(Avance.de("robleda")) and m.avance.value > 0)
	await _foto("region")
	var fijo := Vector2(300, 200)
	var antes := m._va_centro + (fijo - m.size / 2.0) / m._va_escala
	m.acercar(1.5, fijo)
	_ver("al acercar no se mueve lo que hay bajo el ratón", antes.distance_to(m._va_centro + (fijo - m.size / 2.0) / m._va_escala) < 1.0)
	for i in 40:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = true
		e.position = m.size / 2.0
		m._gui_input(e)
	await _cuadros(90)
	_ver("con la rueda se llega a ver el mundo entero", is_equal_approx(m._va_escala, m._lejos()) and m.titulo.text == "El mundo")
	_ver("y el del mundo entero", m.avance.value == Avance.ciento(Avance.total()) and m.avance.value < Avance.ciento(Avance.de("robleda")))
	await _foto("mundo-empezando")
	m.cambiar(m.zonas.find("robleda") - m._i)
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_DPAD_RIGHT
	b.pressed = true
	Input.parse_input_event(b)
	await _cuadros(3)
	_ver("la cruceta pasa a otra región", m.zonas[m._i] == "bosque" and m.titulo.text == "Bosque de las Campanas")
	b = b.duplicate()
	b.pressed = false
	Input.parse_input_event(b)
	m.cambiar(0)
	m._mover(Vector2(9000, 9000))
	_ver("arrastrando no se sale del papel", m._va_centro.x >= 0.0 and m._va_centro.y >= 0.0)
	_ver("lo no pisado no sale ni con nombre", m._hojas.keys() == ["robleda", "bosque"])
	_e.hud.paneles._cerrar()
	await _cuadros(3)
	for ya: String in ["cofre_plaza", "bestia_plaza", "cofre_tumba", "centinela", "cofre_orilla", "cofre_campamento", "cofre_lago"]:
		Partida.banderas[ya] = true
	await _abrir(todos, ["robleda", "bosque", "mina", "pantano"], "pantano", true)
	Partida.mapas.pantano.visto = Partida.mapas.pantano.visto.left(400).rpad(Partida.mapas.pantano.visto.length(), "0")
	_e.hud.paneles._mapa.cambiar(0)
	_e.hud.paneles._mapa.mundo()
	await _cuadros(90)
	await _foto("mundo-sin-secretos")
	_e.hud.paneles._cerrar()
	await _cuadros(3)
	await _abrir(todos, todos.keys(), "pantano", false)
	m = _e.hud.paneles._mapa
	m.mundo()
	await _cuadros(90)
	await _foto("mundo-todo")
	m.cambiar(m.zonas.find("cripta") - m._i)
	await _cuadros(60)
	_ver("lo de bajo tierra se mira aparte", m._hondo)
	await _foto("bajo-tierra")
	m.acercar(0.45, m.size / 2.0)
	await _cuadros(60)
	await _foto("bajo-tierra-lejos")
	_e.hud.paneles._cerrar()
	printerr("MAPAMUNDI: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _abrir(todos: Dictionary, cuales: Array, donde: String, parcial: bool) -> void:
	Partida.mapas = {}
	_e._poner_zona(StringName(donde))
	for z: String in cuales:
		Partida.mapas[z] = todos[z].duplicate()
	if parcial and "bosque" in cuales: # medio bosque por ver
		var d: Dictionary = Partida.mapas.bosque
		var w := int(ceil(d.ancho / float(d.celda)))
		var v: String = d.visto
		for n in v.length():
			if n % w > w / 2 + int(3.0 * sin(n / w * 0.6)):
				v[n] = "0"
		d.visto = v
	var m: ZonaMapa = Juego.zona
	for n in m._visto.size():
		m._visto[n] = 50
	Partida.plumas = [{"zona": "robleda", "x": -20, "y": 0, "z": 4, "texto": "Rosa miente", "vida": 0}, {"zona": "bosque", "x": 30, "y": 0, "z": 50, "texto": "Volver con mejor pico", "vida": 0}]
	var u := m._util.get_center()
	Juego.heroe.colocar(Transform3D(Basis(), m.punto(u.x, u.y)))
	Juego.modo = Juego.Modo.JUGANDO
	_e.hud.paneles.abrir_mapa()
	await _cuadros(20)


func _foto(nombre: String) -> void:
	if _fotos == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_fotos, nombre])


func _cuadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	if not bien:
		_fallos += 1
