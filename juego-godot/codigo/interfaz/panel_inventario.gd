class_name PanelInventario
extends HBoxContainer
## Las casillas del inventario a la izquierda y, a la derecha, lo que se cuenta de la que está señalada.

signal cambiado(id: String)        ## se ha puesto otra ropa: hay que volver a dibujar

const COLUMNAS := 7
const CASILLA := 118
const ORO := Color(1, 0.83, 0.42)
const CLARO := Color(1, 0.95, 0.85)

var _primera: Button
var _dibujo := TextureRect.new()
var _nombre := _texto(34, ORO)
var _cuenta := _texto(26, CLARO)
var _uso := _texto(24, Color(0.66, 0.86, 1.0))


func _ready() -> void:
	add_theme_constant_override("separation", 36)
	var izq := VBoxContainer.new()
	izq.add_theme_constant_override("separation", 10)
	add_child(izq)
	for a: Dictionary in Inventario.apartados():
		izq.add_child(_titulo(a.titulo))
		var g := GridContainer.new()
		g.columns = COLUMNAS
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 10)
		izq.add_child(g)
		for c: Dictionary in a.cosas:
			g.add_child(_casilla(c))
		# las casillas vacías completan la fila: no dicen cuánto falta por encontrar
		for i in posmod(-a.cosas.size(), COLUMNAS) if a.cosas else COLUMNAS:
			var hueco := Panel.new()
			hueco.custom_minimum_size = Vector2.ONE * CASILLA
			hueco.add_theme_stylebox_override("panel", _marco(Color(0.05, 0.04, 0.08, 0.55), Color(0.3, 0.24, 0.28, 0.6), 2))
			g.add_child(hueco)
	add_child(_ficha())


## Señala lo primero nuevo; si no hay nada nuevo, la espada.
func enfocar() -> void:
	if _primera:
		_primera.grab_focus()


func _ficha() -> Control:
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.custom_minimum_size.y = 580 # cabe el texto más largo: la ventana no salta al cambiar de casilla
	var s := _marco(Color(0.05, 0.04, 0.08, 0.6), Color(0.45, 0.34, 0.26), 2)
	s.set_content_margin_all(26)
	p.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	var caja := CenterContainer.new()
	caja.custom_minimum_size.y = 222
	v.add_child(caja)
	_puntos(_dibujo)
	caja.add_child(_dibujo)
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l: Label in [_nombre, _cuenta, _uso]:
		v.add_child(l)
	return p


func _casilla(c: Dictionary) -> Button:
	var b := Button.new()
	b.name = c.id
	b.custom_minimum_size = Vector2.ONE * CASILLA
	var nuevo := Inventario.es_nuevo(c.id)
	var borde := Color(0.95, 0.7, 0.28) if nuevo else Color(0.45, 0.34, 0.26)
	b.add_theme_stylebox_override("normal", _marco(Color(0.13, 0.10, 0.16), borde, 3 if nuevo else 2))
	for como: String in ["hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(como, _marco(Color(0.27, 0.20, 0.24) if como != "focus" else Color.TRANSPARENT, Color(1, 0.9, 0.62), 4))
	var t := TextureRect.new()
	_puntos(t)
	_poner_dibujo(t, c.dibujo, 2)
	t.position = ((Vector2.ONE * CASILLA - t.custom_minimum_size) / 2).floor()
	b.add_child(t)
	if c.cuantos >= 0:
		b.add_child(_rotulo(str(c.cuantos), Color(1, 0.66, 0.5) if c.llena else CLARO, 26, HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_BOTTOM))
	if c.get("puesta", false):
		b.add_child(_rotulo("puesta", Color(0.66, 0.86, 1.0), 18, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_BOTTOM))
	if c.has("usar"):
		b.pressed.connect(func() -> void:
			c.usar.call()
			cambiado.emit(c.id))
	if nuevo:
		b.add_child(_rotulo("nuevo", ORO, 18, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP))
	b.focus_entered.connect(_contar.bind(c))
	b.mouse_entered.connect(b.grab_focus)
	if not _primera or (nuevo and not _primera.has_meta(&"nuevo")):
		_primera = b
		if nuevo:
			b.set_meta(&"nuevo", true)
	return b


func _contar(c: Dictionary) -> void:
	_poner_dibujo(_dibujo, c.dibujo, 5)
	_nombre.text = c.nombre
	_cuenta.text = c.texto
	_uso.text = c.uso
	_uso.visible = c.uso != ""


## Cada punto del dibujo ocupa puntos enteros de pantalla: así queda nítido.
func _poner_dibujo(t: TextureRect, ruta: String, veces: int) -> void:
	t.texture = load(ruta)
	t.custom_minimum_size = t.texture.get_size() * veces
	t.size = t.custom_minimum_size


func _puntos(t: TextureRect) -> void:
	t.texture_filter = TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = MOUSE_FILTER_IGNORE


func _titulo(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", ORO)
	return l


func _rotulo(t: String, color: Color, tam: int, lado: HorizontalAlignment, alto: VerticalAlignment) -> Label:
	var l := Label.new()
	l.text = t
	l.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 7)
	l.horizontal_alignment = lado
	l.vertical_alignment = alto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l


func _texto(tam: int, color: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


func _marco(fondo: Color, borde: Color, grueso: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grueso)
	s.set_corner_radius_all(4)
	return s
