class_name TarjetaDialogo
extends Control
## El cuadro de las conversaciones: el retrato en su marco, con el cielo o la penumbra de donde se está, el nombre y lo que dice.
## Quien habla sin retrato (un letrero, un pensamiento) usa el cuadro entero.

const ORO := Color(0.93, 0.74, 0.42)
const MARCO := Rect2(176, 560, 392, 452)      ## el retrato
const CUADRO := Rect2(140, 772, 1640, 262)    ## lo que se lee
const ESCALA := 2.0                           ## cada punto del retrato ocupa puntos enteros de pantalla

var texto := Label.new()
var nombre := Label.new()
var etiqueta := Control.new()
var _oficio := Label.new()
var _sigue := Label.new()
var _marco := Control.new()
var _cielo := TextureRect.new()
var _retrato := TextureRect.new()
var _sombra := TextureRect.new()
var _t := 0.0
var _entra := 1.0
var _pagina := 0
var _paginas := 1


func _init() -> void:
	size = Vector2(1920, 1080)
	mouse_filter = MOUSE_FILTER_IGNORE
	_marco.position = MARCO.position
	_marco.size = MARCO.size
	_marco.clip_contents = true
	add_child(_marco)
	_cielo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cielo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cielo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_marco.add_child(_cielo)
	_marco.add_child(_retrato)
	_retrato.texture_filter = TEXTURE_FILTER_NEAREST
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_SCALE
	_sombra.texture = _degradado(Color(0.05, 0.03, 0.06, 0.0), Color(0.05, 0.03, 0.06, 0.75), 0.72)
	_sombra.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_marco.add_child(_sombra)
	var borde := Control.new() # encima del retrato
	borde.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	borde.mouse_filter = MOUSE_FILTER_IGNORE
	borde.draw.connect(func() -> void:
		if _marco.visible:
			_filete(borde, MARCO))
	add_child(borde)
	add_child(etiqueta)
	etiqueta.add_child(nombre)
	etiqueta.add_child(_oficio)
	var letra: Font = load("res://arte/letra/cinzel-700.woff2")
	nombre.add_theme_font_override("font", letra)
	nombre.add_theme_font_size_override("font_size", 38)
	nombre.add_theme_color_override("font_color", Color(1, 0.86, 0.55))
	_oficio.add_theme_font_size_override("font_size", 22)
	_oficio.add_theme_color_override("font_color", Color(0.80, 0.68, 0.58))
	texto.add_theme_font_size_override("font_size", 31)
	texto.add_theme_color_override("font_color", Color(1, 0.95, 0.86))
	texto.add_theme_constant_override("line_spacing", 6)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	add_child(texto)
	_sigue.add_theme_font_size_override("font_size", 22)
	_sigue.add_theme_color_override("font_color", ORO)
	_sigue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_sigue)


## "Marta, la tabernera" se parte en el nombre y el oficio.
func presentar(quien: String, retrato: Texture2D) -> void:
	var cabe := get_parent_area_size()
	position = Vector2((cabe.x - 1920.0) / 2.0, cabe.y - 1080.0) # abajo y centrada en cualquier pantalla
	var partes := quien.split(", ", true, 1)
	var con_cara := retrato != null
	var x := MARCO.end.x + 44.0 if con_cara else CUADRO.position.x + 60.0
	nombre.text = partes[0]
	_oficio.text = partes[1] if partes.size() > 1 else ""
	etiqueta.visible = quien != ""
	etiqueta.position = Vector2(x, CUADRO.position.y + 18)
	_oficio.position = Vector2(nombre.get_minimum_size().x + 18, 17)
	texto.position = Vector2(x, CUADRO.position.y + (72 if quien != "" else 36))
	# primero el mínimo: con el de un cuadro sin retrato, más ancho, el tamaño no encogía y el texto se salía
	texto.custom_minimum_size.x = CUADRO.end.x - 56 - x
	texto.size = Vector2(texto.custom_minimum_size.x, 0)
	_sigue.size = Vector2(500, 30)
	_sigue.position = CUADRO.end - Vector2(536, 44)
	_marco.visible = con_cara
	if con_cara:
		_cielo.texture = _detras()
		_retrato.texture = retrato
		var k := ESCALA if retrato.get_height() < 260 else MARCO.size.y / retrato.get_height()
		if retrato.get_height() < 100: # un dibujo pequeño, de los de antes
			k = floorf(MARCO.size.y * 0.8 / retrato.get_height())
		_retrato.size = retrato.get_size() * k
	_t = 0.0
	_entra = 0.0
	visible = true
	queue_redraw()
	get_child(1).queue_redraw()


## Pone lo que se lee. Si no cabe en tres renglones, encoge la letra un poco.
func escribir(t: String) -> void:
	texto.text = t
	for tam: int in [31, 28, 25]:
		texto.add_theme_font_size_override("font_size", tam)
		texto.size.y = 0
		if texto.get_line_count() * texto.get_line_height() <= 158:
			break


## Cada cuadro mientras se lee. "hablando": aún están saliendo letras.
func seguir(hablando: bool, pagina: int, paginas: int, delta: float) -> void:
	_t += delta
	_entra = minf(1.0, _entra + delta * 5.0)
	modulate.a = _entra
	if pagina != _pagina or paginas != _paginas:
		_pagina = pagina
		_paginas = paginas
		queue_redraw()
	var brinco := roundf(absf(sin(_t * 9.0)) * 1.4) * 2.0 if hablando else 0.0
	_retrato.position = Vector2(roundf((MARCO.size.x - _retrato.size.x) / 2.0), MARCO.size.y - _retrato.size.y + 6.0 - brinco + roundf((1.0 - _entra) * 14.0) * 2.0)
	_sigue.text = "%s · %s  ▼" % [Controles.aceptar() if Controles.con_mando else Controles.nombre(&"hablar"), "Seguir" if pagina < paginas - 1 else "Terminar"]
	_sigue.modulate.a = 0.4 if hablando else 0.75 + 0.25 * sin(_t * 5.0)


## Lo que se ve tras la cabeza: el cielo que hace o, bajo techo, la penumbra del sitio.
func _detras() -> Texture2D:
	var z := Juego.zona as ZonaMapa
	if z and not z is ZonaCueva:
		var h := Ambiente.hora()
		var cual := "noche" if h > 0.6 and h < 0.95 else "atardecer" if h > 0.44 and h <= 0.6 else "dia"
		return load("res://arte/cielo/%s.png" % cual)
	return _degradado(Color(0.30, 0.20, 0.17), Color(0.08, 0.06, 0.11))


func _degradado(arriba: Color, abajo: Color, desde := 0.0) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, arriba)
	g.set_color(1, abajo)
	g.set_offset(0, desde)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 8
	t.height = 128
	t.fill_to = Vector2(0, 1)
	return t


func _draw() -> void:
	draw_rect(CUADRO.grow(10), Color(0, 0, 0, 0.28))
	var a := Color(0.17, 0.10, 0.10, 0.97)
	var b := Color(0.07, 0.045, 0.08, 0.97)
	var r := CUADRO
	draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [a, a, b, b])
	_filete(self, r)
	if etiqueta.visible:
		var x := etiqueta.position.x
		var y := texto.position.y - 8.0
		draw_line(Vector2(x, y), Vector2(r.end.x - 56, y), Color(ORO, 0.30), 2.0)
	if _paginas > 1: # por qué página va
		for i in _paginas:
			_rombo(self, Vector2(texto.position.x + 8 + i * 24, r.end.y - 29), 6.0, ORO if i == _pagina else Color(ORO, 0.28))


## Marco doble con un rombo en cada esquina.
func _filete(c: Control, r: Rect2) -> void:
	c.draw_rect(r.grow(3), Color(0.10, 0.05, 0.05), false, 6.0)
	c.draw_rect(r, ORO, false, 3.0)
	c.draw_rect(r.grow(-9), Color(ORO, 0.35), false, 1.5)
	for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		_rombo(c, p, 13.0, Color(0.10, 0.05, 0.05))
		_rombo(c, p, 9.0, ORO)
		_rombo(c, p, 4.0, Color(0.62, 0.17, 0.14))


func _rombo(c: Control, p: Vector2, k: float, color: Color) -> void:
	c.draw_colored_polygon([p + Vector2(0, -k), p + Vector2(k, 0), p + Vector2(0, k), p + Vector2(-k, 0)], color)
