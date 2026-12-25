class_name Paneles
extends Control
## Lo que se lee: conversaciones, menús cortos, cuaderno, mapa, plumas y el comienzo de una partida.
## Mientras hay algo abierto, el mundo espera.

signal comenzar(nombre: String, motivo: int)

var _abierto: Control
var _paginas: PackedStringArray = []
var _pagina := 0
var _letras := 0.0
var _al_acabar := Callable()
var _nombre: Label
var _etiqueta: PanelContainer     ## el nombre de quien habla, encima del cuadro
var _texto: Label
var _sigue: Label
var _retrato: TextureRect
var _dialogo: Control
var _listo := 0.0
var _mapa: MapaDibujado
var _al_escribir := Callable()
var _inventario := false      ## abierto; en los demás menús, Tab sirve para pasar de un botón a otro


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_hacer_dialogo()
	Juego.conversacion.connect(_conversar)
	Juego.eleccion.connect(_elegir)
	Juego.almacen_abierto.connect(abrir_almacen)


# ---- Piezas ----------------------------------------------------------------------------------------

func _caja(tam: Vector2, papel := false) -> Array:
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.02, 0.06, 0.6)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fondo)
	var p := PanelContainer.new()
	p.custom_minimum_size = tam
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	if papel:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("efe2c4")
		s.border_color = Color("8a5a2a")
		s.set_border_width_all(5)
		s.set_content_margin_all(34)
		p.add_theme_stylebox_override("panel", s)
	fondo.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	return [fondo, v]


func _letrero(texto: String, tam := 26, color := Color(1, 0.95, 0.85), centro := false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if color.get_luminance() < 0.5:
		l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	return l


func _boton(texto: String, hace: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.pressed.connect(hace)
	return b


func ocupado() -> bool:
	return _abierto != null


## El cuaderno trae su propia ayuda.
func en_cuaderno() -> bool:
	return _abierto and _abierto.get_child_count() > 0 and _abierto.get_child(0) is Cuaderno


func en_mapa() -> bool:
	return is_instance_valid(_mapa)


func en_dialogo() -> bool:
	return _abierto == _dialogo


func _abrir(c: Control) -> void:
	if _abierto and _abierto != _dialogo and _abierto != c: # el que hubiera se quita: si no, se queda debajo para siempre
		_abierto.queue_free()
	_abierto = c
	_listo = 0.12
	if Juego.modo == Juego.Modo.JUGANDO:
		get_tree().paused = true
		Juego.modo = Juego.Modo.LEYENDO


func _cerrar() -> void:
	if _abierto and _abierto != _dialogo:
		_abierto.queue_free()
	_dialogo.visible = false
	_abierto = null
	_mapa = null
	_inventario = false
	if Juego.modo == Juego.Modo.LEYENDO:
		get_tree().paused = false
		Juego.modo = Juego.Modo.JUGANDO


# ---- Conversación ------------------------------------------------------------------------------------

func _hacer_dialogo() -> void:
	_dialogo = Control.new()
	_dialogo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dialogo.mouse_filter = MOUSE_FILTER_IGNORE
	_dialogo.visible = false
	add_child(_dialogo)
	_retrato = TextureRect.new()
	_retrato.texture_filter = TEXTURE_FILTER_NEAREST
	_retrato.stretch_mode = TextureRect.STRETCH_SCALE
	_dialogo.add_child(_retrato)
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	p.offset_left = 210
	p.offset_right = -210
	p.offset_top = -290
	p.offset_bottom = -56
	_dialogo.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	_texto = _letrero("", 32)
	_texto.size_flags_vertical = SIZE_EXPAND_FILL
	_texto.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	v.add_child(_texto)
	_sigue = _letrero("▼", 24, Color(1, 0.83, 0.42))
	_sigue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_sigue)
	_etiqueta = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.35, 0.13, 0.1)
	s.border_color = Color(1, 0.88, 0.65)
	s.set_border_width_all(3)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	_etiqueta.add_theme_stylebox_override("panel", s)
	_etiqueta.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_etiqueta.grow_vertical = GROW_DIRECTION_BEGIN
	_etiqueta.offset_left = 240
	_etiqueta.offset_bottom = -272 # monta un poco sobre el borde del cuadro
	_dialogo.add_child(_etiqueta)
	_nombre = _letrero("", 30, Color(1, 0.9, 0.68))
	_nombre.autowrap_mode = TextServer.AUTOWRAP_OFF
	_etiqueta.add_child(_nombre)


func _conversar(quien: String, paginas: PackedStringArray, retrato: Texture2D, al_acabar: Callable) -> void:
	if _abierto:
		_cerrar()
	_paginas = paginas
	_pagina = 0
	_letras = 0.0
	_al_acabar = al_acabar
	_nombre.text = quien
	_etiqueta.visible = quien != ""
	_etiqueta.reset_size()
	_texto.text = Controles.en_texto(paginas[0])
	_retrato.texture = retrato
	_retrato.visible = retrato != null
	if retrato: # cada punto del dibujo ocupa puntos enteros de pantalla: así queda nítido
		var k := maxi(1, int(440.0 / retrato.get_height()))
		_retrato.size = retrato.get_size() * k
		_retrato.position = Vector2(260, 1080 - 290 - _retrato.size.y)
	_dialogo.visible = true
	_abrir(_dialogo)


func _pasar() -> void:
	if _letras < _texto.text.length():
		_letras = 9999.0
		return
	_pagina += 1
	_letras = 0.0
	if _pagina < _paginas.size():
		_texto.text = Controles.en_texto(_paginas[_pagina])
		Sonido.tocar("hablar", 0.7)
		return
	var sigue := _al_acabar
	_cerrar()
	if sigue.is_valid():
		sigue.call()


# ---- Menú corto ------------------------------------------------------------------------------------------

func _elegir(titulo: String, opciones: Array) -> void:
	var c := _caja(Vector2(900, 0))
	c[1].add_child(_letrero(titulo, 36, Color(1, 0.83, 0.42), true))
	var pega := _letrero("", 24, Color(1, 0.7, 0.6), true)
	var primero: Button
	for o: Dictionary in opciones:
		var b := _boton(o.texto, func() -> void:
			if not o.puede:
				pega.text = o.pega
				Sonido.tocar("bloqueo", 0.4)
				return
			_cerrar()
			if o.hace.is_valid():
				o.hace.call())
		if not o.puede:
			b.modulate = Color(0.65, 0.6, 0.62)
		c[1].add_child(b)
		if not primero:
			primero = b
	c[1].add_child(pega)
	_abrir(c[0])
	primero.grab_focus()


# ---- Escribir (nombre, nota de una pluma) ------------------------------------------------------------------

func _escribir(c: VBoxContainer, largo: int, texto: String) -> LineEdit:
	var e := LineEdit.new()
	e.max_length = largo
	e.text = texto
	e.custom_minimum_size = Vector2(0, 62)
	e.add_theme_font_size_override("font_size", 32)
	c.add_child(e)
	e.grab_focus.call_deferred()
	return e


func clavar_pluma() -> void:
	var c := _caja(Vector2(900, 0))
	c[1].add_child(_letrero("Clavas una pluma. ¿Qué escribes?", 32, Color(1, 0.83, 0.42), true))
	var e := _escribir(c[1], 80, "")
	var fin := func(_t := "") -> void:
		var p := Juego.heroe.global_position
		var d := {"zona": String(Juego.zona.id), "x": p.x, "y": p.y, "z": p.z, "texto": e.text.strip_edges(), "vida": Partida.vida}
		Partida.plumas.append(d)
		_cerrar()
		Juego.zona.poner_pluma(d)
		Partida.guardar()
		Sonido.tocar("pagina")
	e.text_submitted.connect(fin)
	c[1].add_child(_boton("Clavarla", fin))
	c[1].add_child(_boton("Dejarlo", _cerrar))
	_abrir(c[0])


# ---- Cuaderno ------------------------------------------------------------------------------------------------

func abrir_cuaderno() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.02, 0.06, 0.72)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fondo)
	var libro := Cuaderno.new()
	fondo.add_child(libro)
	libro.position = (Vector2(1920, 1080) - Cuaderno.LIBRO) / 2 - Vector2(60, 20)
	_abrir(fondo)


# ---- Inventario ------------------------------------------------------------------------------------------------

func abrir_inventario(en := "") -> void:
	var c := _caja(Vector2(1560, 0))
	c[1].add_child(_letrero("Inventario", 38, Color(1, 0.83, 0.42), true))
	var todo := PanelInventario.new()
	c[1].add_child(todo)
	c[1].add_child(_boton("Cerrar", _cerrar))
	_abrir(c[0])
	_inventario = true
	todo.enfocar()
	todo.cambiado.connect(func(id: String) -> void: abrir_inventario.call_deferred(id))
	var b := todo.find_child(en, true, false) as Button if en != "" else null
	if b:
		b.grab_focus()
	Inventario.marcar_visto()
	Sonido.tocar("pagina")


# ---- Almacén ----------------------------------------------------------------------------------------------------

func abrir_almacen() -> void:
	var c := _caja(Vector2(1240, 0))
	c[1].add_child(_letrero("Almacén", 38, Color(1, 0.83, 0.42), true))
	c[1].add_child(_letrero("Lo guardado aquí no se pierde al caer. Lo de la bolsa, sí.", 24, Color(1, 0.95, 0.85), true))
	var filas := PanelAlmacen.new()
	c[1].add_child(filas)
	c[1].add_child(_boton("Cerrar", func() -> void:
		_cerrar()
		Partida.guardar()))
	_abrir(c[0])
	filas.enfocar()
	Sonido.tocar("cofre", 0.5)


# ---- Mapa -------------------------------------------------------------------------------------------------------

func abrir_mapa() -> void:
	if not Juego.zona is ZonaMapa:
		return
	Juego.zona.guardar_mapa()
	var c := _caja(Vector2(1800, 1000), true)
	var titulo := _letrero("", 40, Color("7a3a12"), true)
	c[1].add_child(titulo)
	var avance := _barra_de_avance()
	c[1].add_child(avance)
	var medio := HBoxContainer.new()
	medio.size_flags_vertical = SIZE_EXPAND_FILL
	medio.add_theme_constant_override("separation", 28)
	c[1].add_child(medio)
	_mapa = MapaDibujado.new()
	_mapa.size_flags_horizontal = SIZE_EXPAND_FILL
	_mapa.titulo = titulo
	_mapa.avance = avance
	medio.add_child(_mapa)
	_mapa.empezar()
	if _mapa.zonas.size() > 1:
		var estampas := _mapa.estampas(780.0)
		medio.add_child(estampas)
		medio.move_child(estampas, 0)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 24)
	c[1].add_child(fila)
	if _mapa.zonas.size() > 1:
		fila.add_child(_boton("◀", func() -> void: _mapa.cambiar(-1)))
	var cerrar := _boton("Cerrar", _cerrar)
	fila.add_child(cerrar)
	fila.add_child(_boton("Ver el mundo", func() -> void: _mapa.mundo()))
	if _mapa.zonas.size() > 1:
		fila.add_child(_boton("▶", func() -> void: _mapa.cambiar(1)))
	_abrir(c[0])
	cerrar.grab_focus()
	Sonido.tocar("pagina")


## La barra con el tanto por ciento, encima del mapa.
func _barra_de_avance() -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(460, 30)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.show_percentage = false
	for n: Array in [["background", Color("cdb890")], ["fill", Color("a8561c")]]:
		var s := StyleBoxFlat.new()
		s.bg_color = n[1]
		s.set_corner_radius_all(5)
		b.add_theme_stylebox_override(n[0], s)
	var l := Label.new()
	l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color("fff6e0"))
	l.add_theme_color_override("font_outline_color", Color("2a1a0a"))
	l.add_theme_constant_override("outline_size", 7)
	b.add_child(l)
	return b


# ---- Comienzo de una partida ----------------------------------------------------------------------------------

func preguntar_quien() -> void:
	var c := _caja(Vector2(900, 0))
	c[1].add_child(_letrero("¿Cómo te llamas?", 40, Color(1, 0.83, 0.42), true))
	var e := _escribir(c[1], 14, "")
	var fin := func(_t := "") -> void:
		var n := e.text.strip_edges()
		if n == "" and Controles.con_mando: # con el mando no se puede escribir
			n = "Viajero"
		if n == "":
			return
		_cerrar()
		_preguntar_motivo(n)
	e.text_submitted.connect(fin)
	c[1].add_child(_boton("Seguir", fin))
	c[1].add_child(_boton("Volver", _cerrar))
	_abrir(c[0])


func _preguntar_motivo(como: String) -> void:
	var c := _caja(Vector2(1500, 0))
	c[1].add_child(_letrero("%s, ¿por qué dejas tu casa?" % como, 40, Color(1, 0.83, 0.42), true))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 26)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	c[1].add_child(fila)
	var primero: Button
	for i in Dialogos.MOTIVOS.size():
		var m: Dictionary = Dialogos.MOTIVOS[i]
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 12)
		fila.add_child(v)
		var t := TextureRect.new()
		t.texture = load("res://arte/historia/%s.png" % m.dibujo)
		t.texture_filter = TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.custom_minimum_size = Vector2(340, 420)
		v.add_child(t)
		var b := _boton(m.corto, func() -> void:
			_cerrar()
			comenzar.emit(como, i))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(340, 96)
		v.add_child(b)
		if not primero:
			primero = b
	_abrir(c[0])
	primero.grab_focus()


# ---- Teclas ----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var real := delta / maxf(0.001, Engine.time_scale)
	_listo -= real
	if _abierto == _dialogo and _dialogo.visible:
		_letras += real * 62.0
		_texto.visible_characters = int(_letras)
		_sigue.text = "%s · %s  ▼" % [Controles.aceptar() if Controles.con_mando else Controles.nombre(&"hablar"), "Seguir" if _pagina < _paginas.size() - 1 else "Terminar"]
		_sigue.modulate.a = 1.0 if _letras >= _texto.text.length() else 0.45


func _input(e: InputEvent) -> void:
	if not _abierto or _listo > 0.0:
		return
	if _abierto == _dialogo:
		if e.is_action_pressed("hablar") or e.is_action_pressed("atacar") or e.is_action_pressed("ui_accept") or e.is_action_pressed("pausa"):
			get_viewport().set_input_as_handled()
			_pasar()
	elif e.is_action_pressed("ui_accept") and e is InputEventJoypadButton and get_viewport().gui_get_focus_owner() is LineEdit:
		get_viewport().set_input_as_handled()
		Controles.con_mando = true # el aviso de Controles llega después que este
		var linea: LineEdit = get_viewport().gui_get_focus_owner()
		linea.text_submitted.emit(linea.text)
	elif e.is_action_pressed("pausa") or e.is_action_pressed("ui_cancel") or (Juego.modo == Juego.Modo.LEYENDO and not get_viewport().gui_get_focus_owner() is LineEdit and (e.is_action_pressed("mapa") or e.is_action_pressed("cuaderno") or (_inventario and e.is_action_pressed("inventario")))):
		get_viewport().set_input_as_handled()
		_cerrar()
	elif _mapa and (e is InputEventJoypadButton or e is InputEventJoypadMotion or e is InputEventKey):
		# flechas y palanca mueven el mapa (lo hace él); la cruceta pasa de una región a otra
		var lado := int(e.is_action_pressed("ui_right")) - int(e.is_action_pressed("ui_left"))
		if e is InputEventJoypadButton and e.is_pressed() and e.button_index == JOY_BUTTON_Y:
			_mapa.mundo()
		elif e is InputEventJoypadButton and lado != 0:
			_mapa.cambiar(lado)
		elif not (e.is_action("ui_left") or e.is_action("ui_right") or e.is_action("ui_up") or e.is_action("ui_down")):
			return
		get_viewport().set_input_as_handled()
