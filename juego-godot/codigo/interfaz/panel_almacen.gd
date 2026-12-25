class_name PanelAlmacen
extends VBoxContainer
## Las filas del almacén: lo que llevas, lo que hay guardado y los botones para pasarlo de un lado a otro.

var _filas := {}
var _todo := Button.new()


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(_fila("", "En la bolsa", "Guardado", Color(1, 0.83, 0.42)))
	for m: String in Recursos.GUARDABLES:
		var f := _fila(m, "", "", Color(1, 0.95, 0.85))
		add_child(f)
	_todo.text = "Guardar todo lo que llevo"
	_todo.pressed.connect(func() -> void:
		var n := 0
		for m: String in Recursos.GUARDABLES:
			n += Recursos.mover(m, 9999)
		Sonido.tocar("madera" if n > 0 else "bloqueo", 0.5)
		refrescar())
	add_child(_todo)
	refrescar()


func enfocar() -> void:
	_todo.grab_focus()


func _fila(m: String, bolsa: String, dentro: String, color: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var icono := TextureRect.new()
	icono.custom_minimum_size = Vector2(66, 60)
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(icono)
	var nombre := _texto("Monedas" if m == "moneda" else m.capitalize(), 190, color, HORIZONTAL_ALIGNMENT_LEFT)
	h.add_child(nombre)
	var izq := _texto(bolsa, 200, color)
	h.add_child(izq)
	if m == "":
		icono.custom_minimum_size.y = 0
		h.add_child(_texto("", 392, color))
	else:
		icono.texture = load("res://arte/objetos/%s.png" % m)
		for q: Array in [["◀ Todo", -9999], ["◀ 1", -1], ["1 ▶", 1], ["Todo ▶", 9999]]:
			var b := Button.new()
			b.text = q[0]
			b.custom_minimum_size = Vector2(112 if absi(q[1]) > 1 else 70, 0)
			b.pressed.connect(func() -> void:
				Sonido.tocar("paso" if Recursos.mover(m, q[1]) != 0 else "bloqueo", 0.7)
				refrescar())
			h.add_child(b)
	var der := _texto(dentro, 200, color)
	h.add_child(der)
	if m != "":
		_filas[m] = [izq, der]
	return h


func _texto(t: String, ancho: float, color: Color, lado := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = ancho
	l.horizontal_alignment = lado
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", color)
	return l


func refrescar() -> void:
	for m: String in _filas:
		var lleva := int(Partida.materiales[m])
		var hay := int(Partida.almacen.get(m, 0))
		_filas[m][0].text = "%d%s" % [lleva, "  (llena)" if Recursos.hueco(m) == 0 else ""]
		_filas[m][1].text = "%d%s" % [hay, "  (lleno)" if hay >= Recursos.cabe(m) else ""]
