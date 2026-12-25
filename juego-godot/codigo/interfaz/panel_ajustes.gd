class_name PanelAjustes
extends Control
## Configuración: sonido con barras, botones del teclado y del mando, juego e imagen. Se abre desde la pausa y desde la portada.

signal cerrado

const PESTANAS := ["Sonido", "Controles", "Cámara", "Juego", "Imagen"]
const CREMA := Color(1, 0.95, 0.85)
const ORO := Color(1, 0.83, 0.42)
const ESPERA := 6.0               ## segundos para pulsar el botón nuevo

var _fichas: Array[Button] = []
var _hoja := VBoxContainer.new()
var _rollo := ScrollContainer.new()
var _nota := Label.new()
var _cual := 0
var _pide: Button                 ## el hueco que espera un botón nuevo
var _pide_accion := &""
var _pide_mando := false
var _queda := 0.0
var _sorda := 0.0                 ## tras elegir un botón, un momento sin hacer caso: soltarlo no debe mover el menú


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	theme = _estilo()
	var velo := ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.06, 0.62)
	velo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(velo)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1240, 860)
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	p.add_child(v)
	var titulo := Label.new()
	titulo.text = "Configuración"
	titulo.add_theme_font_override("font", load("res://arte/letra/cinzel-700.woff2"))
	titulo.add_theme_font_size_override("font_size", 50)
	titulo.add_theme_color_override("font_color", Color(1, 0.9, 0.68))
	v.add_child(titulo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	for i in PESTANAS.size():
		var b := Button.new()
		b.text = PESTANAS[i]
		b.toggle_mode = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(_ver.bind(i))
		fila.add_child(b)
		_fichas.append(b)
	_rollo.size_flags_vertical = SIZE_EXPAND_FILL
	_rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rollo.follow_focus = true
	v.add_child(_rollo)
	_hoja.size_flags_horizontal = SIZE_EXPAND_FILL
	_hoja.add_theme_constant_override("separation", 10)
	_rollo.add_child(_hoja)
	_nota.add_theme_font_size_override("font_size", 21)
	_nota.add_theme_color_override("font_color", ORO)
	_nota.custom_minimum_size.y = 28
	v.add_child(_nota)
	var volver := Button.new()
	volver.name = "Volver"
	volver.text = "Volver"
	volver.size_flags_horizontal = SIZE_SHRINK_BEGIN
	volver.custom_minimum_size.x = 220
	volver.pressed.connect(cerrar)
	v.add_child(volver)


func abrir() -> void:
	visible = true
	_ver(_cual)
	_fichas[_cual].grab_focus()


func cerrar() -> void:
	_soltar_hueco()
	visible = false
	cerrado.emit()


func _ver(cual: int) -> void:
	_soltar_hueco()
	_cual = cual
	_nota.text = ""
	for i in _fichas.size():
		_fichas[i].set_pressed_no_signal(i == cual)
	for n in _hoja.get_children():
		_hoja.remove_child(n)
		n.queue_free()
	_rollo.scroll_vertical = 0
	match cual:
		0: _sonido()
		1: _controles()
		2: _camara()
		3: _juego()
		4: _imagen()


# ---- Hojas ------------------------------------------------------------------------------------------------

func _sonido() -> void:
	for a: Array in [["Volumen general", &"Master"], ["Música", &"Musica"], ["Ambiente", &"Ambiente"], ["Efectos y voces", &"Efectos"]]:
		var barra := _barra(a[0], Sonido.nivel(a[1]) * 100.0, 0, 100, 5, func(x: float) -> String: return "%d %%" % x if x > 0 else "No",
			func(x: float) -> void: Sonido.poner_nivel(a[1], x / 100.0))
		if a[1] in [&"Efectos", &"Master"]: # estos no suenan en la pausa: se oye una muestra
			barra.value_changed.connect(func(_x: float) -> void: Sonido.tocar("golpe", 0.7))


func _controles() -> void:
	var cabeza := _fila("")
	for t: String in ["Teclado y ratón", "Mando"]:
		var l := Label.new()
		l.text = t
		l.custom_minimum_size.x = 370
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", ORO)
		cabeza.add_child(l)
	for a: Array in Controles.ACCIONES:
		# lo que aún no se ha encontrado no se nombra
		if (a[0] == &"esquivar" and not Partida.sabe(&"dash")) or (a[0] == &"farol" and not Farol.lo_tiene()):
			continue
		var f := _fila(a[1])
		for mando: bool in [false, true]:
			var b := Button.new()
			b.custom_minimum_size.x = 370
			b.clip_text = true
			b.set_meta(&"hueco", [a[0], mando])
			b.pressed.connect(_pedir.bind(b, a[0], mando))
			f.add_child(b)
	_nombrar()
	var r := Button.new()
	r.text = "Volver a los controles de fábrica"
	r.size_flags_horizontal = SIZE_SHRINK_CENTER
	r.pressed.connect(func() -> void:
		Controles.de_fabrica()
		_nombrar()
		_nota.text = "Controles de fábrica puestos.")
	_hoja.add_child(r)
	_nota.text = "Elige un hueco y pulsa el botón que quieras. Se guarda solo."


func _camara() -> void:
	_barra("Velocidad", Controles.velocidad_camara * 100.0, 30, 200, 10, func(x: float) -> String: return "%d %%" % x,
		func(x: float) -> void: Controles.velocidad_camara = x / 100.0)
	_opcion("Invertir izquierda y derecha", func() -> String: return _si(Controles.invertir_camara), func() -> void: Controles.invertir_camara = not Controles.invertir_camara)
	_opcion("Invertir arriba y abajo", func() -> String: return _si(Controles.invertir_vertical), func() -> void: Controles.invertir_vertical = not Controles.invertir_vertical)
	_nota.text = "Girar: %s y %s. Mirar a lo lejos: %s. Acercar: %s." % [Controles.nombre(&"girar_izquierda"), Controles.nombre(&"girar_derecha"), Controles.nombre(&"mirar_arriba"), Controles.nombre(&"acercar")]


func _juego() -> void:
	_opcion("Modo paseo", func() -> String: return _si(Juego.paseo), func() -> void: Juego.paseo = not Juego.paseo)
	_opcion("Minimapa", func() -> String: return _si(Minimapa.puesto()), Minimapa.alternar)


func _imagen() -> void:
	_opcion("Efectos de luz", func() -> String: return ["Bajos", "Medios", "Altos"][Calidad.nivel], Calidad.siguiente)
	_opcion("Niebla con volumen (en Altos)", func() -> String: return _si(Calidad.bruma), Calidad.cambiar_bruma)
	_opcion("Reflejos en el agua (en Altos)", func() -> String: return _si(Calidad.reflejos), Calidad.cambiar_reflejos)
	_opcion("Pantalla completa", func() -> String: return _si(Calidad.completa()), Calidad.cambiar_pantalla)


func _si(v: bool) -> String:
	return "Sí" if v else "No"


# ---- Piezas -------------------------------------------------------------------------------------------------

func _fila(texto: String) -> HBoxContainer:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 14)
	var l := Label.new()
	l.text = texto
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	f.add_child(l)
	_hoja.add_child(f)
	return f


func _barra(texto: String, valor: float, minimo: float, maximo: float, paso: float, dice: Callable, hace: Callable) -> HSlider:
	var f := _fila(texto)
	f.custom_minimum_size.y = 62
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = paso
	s.value = valor
	s.custom_minimum_size.x = 540
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	var n := Label.new()
	n.custom_minimum_size.x = 100
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.text = dice.call(valor)
	s.value_changed.connect(func(x: float) -> void:
		n.text = dice.call(x)
		hace.call(x))
	var l: Label = f.get_child(0)
	s.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", ORO))
	s.focus_exited.connect(func() -> void: l.remove_theme_color_override("font_color"))
	f.add_child(s)
	f.add_child(n)
	return s


func _opcion(texto: String, dice: Callable, hace: Callable) -> void:
	var f := _fila(texto)
	f.custom_minimum_size.y = 62
	var b := Button.new()
	b.custom_minimum_size.x = 300
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.text = dice.call()
	b.pressed.connect(func() -> void:
		hace.call()
		b.text = dice.call())
	f.add_child(b)


# ---- Elegir un botón nuevo --------------------------------------------------------------------------------------

func _huecos() -> Array:
	return _hoja.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta(&"hueco"))


func _nombrar() -> void:
	for b: Button in _huecos():
		var h: Array = b.get_meta(&"hueco")
		b.text = Controles.nombre(h[0], h[1])


func _pedir(b: Button, accion: StringName, mando: bool) -> void:
	_soltar_hueco()
	_pide = b
	_pide_accion = accion
	_pide_mando = mando
	_queda = ESPERA
	b.text = "Pulsa un botón…" if mando else "Pulsa una tecla…"
	_nota.text = "Esc o esperar: se queda como estaba."


func _soltar_hueco() -> void:
	if _pide:
		_pide = null
		_nombrar()


func _process(delta: float) -> void:
	var real := delta / maxf(0.001, Engine.time_scale)
	_sorda -= real
	if _pide:
		_queda -= real
		if _queda <= 0.0:
			_soltar_hueco()
			_nota.text = ""


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if _sorda > 0.0 and not e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		return
	if _pide:
		_escuchar(e)
	elif e.is_action_pressed("pausa") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar()
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		get_viewport().set_input_as_handled()
		_ver(posmod(_cual + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), PESTANAS.size()))
		_fichas[_cual].grab_focus()


func _escuchar(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	var nuevo := e is InputEventJoypadMotion and absf(e.axis_value) > 0.6
	if not e is InputEventJoypadMotion:
		nuevo = e.is_pressed() and not e.is_echo()
	if not nuevo:
		return
	var c := Controles.codigo(e)
	if c == Controles.ESC:
		_soltar_hueco()
		_nota.text = ""
	elif c != "" and Controles.es_de_mando(c) == _pide_mando:
		var antes := {}
		for b: Button in _huecos():
			antes[b] = Controles.nombre(b.get_meta(&"hueco")[0], b.get_meta(&"hueco")[1])
		Controles.asignar(_pide_accion, c)
		var mio := _pide
		_soltar_hueco()
		_nota.text = "Guardado."
		for b: Button in antes:
			if b != mio and b.text != antes[b]:
				_nota.text = "Guardado. Ese botón era de «%s», que ahora usa %s." % [(b.get_parent().get_child(0) as Label).text, b.text]
	else:
		return
	_sorda = 0.25


# ---- Aspecto ------------------------------------------------------------------------------------------------------

static func _forma(fondo: Color, borde: Color, grosor: int, aire: Vector2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.set_corner_radius_all(10)
	s.content_margin_left = aire.x
	s.content_margin_right = aire.x
	s.content_margin_top = aire.y
	s.content_margin_bottom = aire.y
	return s


static func _estilo() -> Theme:
	var t := Theme.new()
	var aire := Vector2(20, 9)
	t.set_stylebox("panel", "PanelContainer", _forma(Color(0.075, 0.055, 0.105, 0.96), Color(1, 0.88, 0.65, 0.35), 2, Vector2(48, 36)))
	t.set_stylebox("normal", "Button", _forma(Color(1, 0.88, 0.65, 0.07), Color(1, 0.88, 0.65, 0.18), 2, aire))
	t.set_stylebox("hover", "Button", _forma(Color(1, 0.62, 0.28, 0.16), Color(1, 0.72, 0.36, 0.6), 2, aire))
	t.set_stylebox("pressed", "Button", _forma(Color(0.76, 0.32, 0.18, 0.75), Color(1, 0.72, 0.36, 0.6), 2, aire))
	t.set_stylebox("hover_pressed", "Button", _forma(Color(0.82, 0.38, 0.2, 0.85), Color(1, 0.72, 0.36, 0.8), 2, aire))
	var foco := _forma(Color.TRANSPARENT, Color(1, 0.8, 0.45), 3, aire)
	foco.draw_center = false
	t.set_stylebox("focus", "Button", foco)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", CREMA)
	t.set_color("font_color", "Label", CREMA)
	t.set_font_size("font_size", "Label", 25)
	t.set_font_size("font_size", "Button", 24)
	t.set_stylebox("slider", "HSlider", _forma(Color(1, 0.88, 0.65, 0.14), Color.TRANSPARENT, 0, Vector2(0, 6)))
	for n: String in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(n, "HSlider", _forma(Color(0.93, 0.5, 0.24), Color.TRANSPARENT, 0, Vector2(0, 6)))
	t.set_icon("grabber", "HSlider", _bola(30, CREMA))
	t.set_icon("grabber_highlight", "HSlider", _bola(38, ORO))
	return t


static func _bola(lado: int, color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	g.colors = PackedColorArray([color, color, Color(color, 0.0)])
	var b := GradientTexture2D.new()
	b.gradient = g
	b.fill = GradientTexture2D.FILL_RADIAL
	b.fill_from = Vector2(0.5, 0.5)
	b.fill_to = Vector2(1.0, 0.5)
	b.width = lado
	b.height = lado
	return b
