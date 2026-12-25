class_name MapaDibujado
extends Control
## El mapa que se pinta solo al explorar: la miniatura a color de la región, tus plumas y dónde estás. Nada más.
## Las miniaturas se hacen con herramientas/hornear_mapas.gd (entregar.sh las rehace en cada entrega).

const NOMBRES := {"robleda": "Robleda", "bosque": "Bosque de las Campanas", "cripta": "La cripta", "mina": "Mina del Espejo",
	"jardin": "Jardín de los Setos", "salas": "Las Salas Calladas",
	"pantano": "Pantano de Juncal", "hondo": "Lo hondo"}
## Sitios que se marcan solos al descubrirlos: bandera que los enseña, bandera de hecho, nombre y dónde está su entrada.
const SITIOS := {"mina": [["reto_visto", "cofre_vertigo2", "Paso del Vértigo", Vector3(55, 4.2, 52)]]}
## El color de cada región: su título y el marco de su estampa.
const COLORES := {"robleda": Color("b0452a"), "bosque": Color("3f7a2c"), "cripta": Color("7a3f8c"), "mina": Color("2a6a9c"),
	"jardin": Color("5f8f2a"), "salas": Color("4a4f9c"),
	"pantano": Color("5a6b2a"), "hondo": Color("2f7a72")}
## La miniatura se mira desde arriba, un poco inclinada: x va recto; z y la altura se juntan en la vertical.
const VISTA := 0.96                                 ## radianes sobre el horizonte
const S := 0.8191915683                             ## sin(VISTA)
const C := 0.5735199861                             ## cos(VISTA)
const ARRIBA := 7.0                                 ## metros de altura que caben por encima del borde norte
const PAPEL := Color("f4e8cc")
const TINTA := Color("2a1a0a")
const ANCHO_NOTA := 300.0

var titulo: Label
var zonas := []
var _i := 0
var _marco := Rect2()
var _hoja := TextureRect.new()
var _tinta := ShaderMaterial.new()
var _estampas := {}


## Tamaño de la miniatura de una zona, en metros de papel.
static func lienzo(marco: Rect2) -> Vector2:
	return Vector2(marco.size.x, marco.size.y * S + ARRIBA * C)


## Dónde cae un punto del mundo en la miniatura, en metros de papel.
static func en_papel(p: Vector3, marco: Rect2) -> Vector2:
	return Vector2(p.x - marco.position.x, (p.z - marco.position.y) * S + (ARRIBA - p.y) * C)


func _ready() -> void:
	_tinta.shader = load("res://sombreadores/mapa.gdshader")
	_hoja.material = _tinta
	_hoja.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hoja.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hoja.show_behind_parent = true
	_hoja.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hoja)
	resized.connect(queue_redraw)


func empezar() -> void:
	zonas = Partida.mapas.keys()
	_i = maxi(0, zonas.find(String(Juego.zona.fuera if Juego.zona.fuera else Juego.zona.id)))
	cambiar(0)


## Una estampa por región ya pisada, para saltar de un mapa a otro.
func estampas(alto_total: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var alto := minf(150.0, alto_total / zonas.size() - 10.0)
	for z: String in zonas:
		var b := Button.new()
		b.custom_minimum_size = Vector2(alto * 16.0 / 9.0, alto)
		b.focus_mode = FOCUS_NONE
		b.pressed.connect(func() -> void: cambiar(zonas.find(z) - _i))
		var foto := TextureRect.new()
		foto.texture = _cargar(z, "_postal.webp")
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		foto.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		foto.mouse_filter = MOUSE_FILTER_IGNORE
		foto.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
		b.add_child(foto)
		var letrero := Label.new()
		letrero.text = NOMBRES.get(z, z)
		letrero.clip_text = true
		letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letrero.add_theme_font_size_override("font_size", 18)
		letrero.add_theme_color_override("font_outline_color", TINTA)
		letrero.add_theme_constant_override("outline_size", 8)
		letrero.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, 8)
		b.add_child(letrero)
		v.add_child(b)
		_estampas[z] = b
	_marcar()
	return v


func _marcar() -> void:
	for z: String in _estampas:
		var s := StyleBoxFlat.new()
		s.bg_color = color(z) if z == zonas[_i] else Color("b9a382")
		s.set_corner_radius_all(4)
		for n: String in ["normal", "pressed"]:
			_estampas[z].add_theme_stylebox_override(n, s)
		var encima := s.duplicate()
		encima.bg_color = s.bg_color.lightened(0.25)
		_estampas[z].add_theme_stylebox_override("hover", encima)
		_estampas[z].modulate = Color.WHITE if z == zonas[_i] else Color(0.86, 0.82, 0.78)


static func color(z: String) -> Color:
	return COLORES.get(z, Color("7a3a12"))


static func _cargar(z: String, cual: String) -> Texture2D:
	var ruta := "res://arte/mapas/" + z + cual
	return load(ruta) if ResourceLoader.exists(ruta) else null


func cambiar(paso: int) -> void:
	_i = posmod(_i + paso, zonas.size())
	var z: String = zonas[_i]
	titulo.text = NOMBRES.get(z, z)
	titulo.add_theme_color_override("font_color", color(z))
	var d: Dictionary = Partida.mapas[z]
	_marco = Rect2(d.x, d.z, d.ancho, d.fondo)
	_hoja.texture = _cargar(z, ".webp")
	_tinta.set_shader_parameter(&"celdas", _cargar(z, "_celdas.png"))
	_tinta.set_shader_parameter(&"metros", lienzo(_marco))
	var w := int(ceil(d.ancho / float(d.celda)))
	var datos: PackedByteArray = d.visto.to_ascii_buffer()
	for n in datos.size():
		datos[n] -= 48
	_tinta.set_shader_parameter(&"visto", ImageTexture.create_from_image(Image.create_from_data(w, datos.size() / w, false, Image.FORMAT_R8, datos)))
	_marcar()
	queue_redraw()


func _draw() -> void:
	if zonas.is_empty():
		return
	var tam := lienzo(_marco)
	var escala := minf(size.x / tam.x, size.y / tam.y)
	var o := ((size - tam * escala) / 2).floor()
	_hoja.position = o
	_hoja.size = tam * escala
	var z: String = zonas[_i]
	var mias := Partida.plumas.filter(func(p: Dictionary) -> bool: return p.zona == z)
	var sitios := []
	for p: Dictionary in mias:
		sitios.append(o + en_papel(Vector3(p.x, p.y, p.z), _marco) * escala)
	var ocupado: Array[Rect2] = []
	for q: Vector2 in sitios:
		ocupado.append(Rect2(q + Vector2(-6, -44), Vector2(30, 48)))
	for n in mias.size():
		if mias[n].texto != "":
			_nota(sitios[n], mias[n].texto, int(mias[n].vida) == Partida.vida, ocupado)
	for n in mias.size():
		_pluma(sitios[n], int(mias[n].vida) == Partida.vida)
	for s: Array in SITIOS.get(z, []):
		if Partida.bandera(s[0]):
			_sitio(o + en_papel(s[3], _marco) * escala, s[2], Partida.bandera(s[1]))
	if z == String(Juego.zona.id):
		var q := o + en_papel(Juego.heroe.global_position, _marco) * escala
		draw_circle(q, 13, TINTA)
		draw_circle(q, 11, PAPEL)
		draw_circle(q, 7, Color("d8281c"))


## Un rombo con su nombre. Verde si ya se ha superado.
func _sitio(q: Vector2, nombre: String, hecho: bool) -> void:
	for d: Array in [[15.0, TINTA], [12.0, PAPEL], [8.0, Color("3f7a2c") if hecho else Color("d8781c")]]:
		draw_colored_polygon([q + Vector2(0, -d[0]), q + Vector2(d[0], 0), q + Vector2(0, d[0]), q + Vector2(-d[0], 0)], d[1])
	var letra := get_theme_default_font()
	draw_string_outline(letra, q + Vector2(20, 7), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, TINTA)
	draw_string(letra, q + Vector2(20, 7), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PAPEL)


func _pluma(q: Vector2, de_ahora: bool) -> void:
	var c := Color("3aa0f0") if de_ahora else Color("c79a5a")
	var hoja := PackedVector2Array([q + Vector2(5, -14), q + Vector2(2, -31), q + Vector2(17, -44), q + Vector2(18, -26)])
	var borde := hoja.duplicate()
	borde.append(hoja[0])
	draw_line(q, q + Vector2(9, -24), PAPEL, 8)
	draw_polyline(borde, PAPEL, 8)
	draw_colored_polygon(hoja, c)
	draw_polyline(borde, TINTA, 2.5, true)
	draw_line(q, q + Vector2(12, -34), TINTA, 3, true)


## La nota va en un papelito junto a su pluma, donde no tape a las demás.
func _nota(q: Vector2, texto: String, de_ahora: bool, ocupado: Array[Rect2]) -> void:
	var letra := get_theme_default_font()
	var t := letra.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, ANCHO_NOTA, 20, 4)
	var caja := t + Vector2(20, 14)
	var r := Rect2(q + Vector2(26, -44), caja)
	for d: Vector2 in [Vector2(26, -44), Vector2(-caja.x - 10, -44), Vector2(26, 6), Vector2(-caja.x - 10, 6), Vector2(-caja.x / 2, 12), Vector2(-caja.x / 2, -caja.y - 50),
			Vector2(26, -caja.y - 50), Vector2(-caja.x - 10, -caja.y - 50), Vector2(26, 60), Vector2(-caja.x - 10, 60)]:
		var prueba := Rect2(q + d, caja)
		if Rect2(Vector2.ZERO, size).encloses(prueba) and not ocupado.any(func(x: Rect2) -> bool: return x.intersects(prueba)):
			r = prueba
			break
	r.position = r.position.clamp(Vector2.ZERO, (size - caja).max(Vector2.ZERO))
	ocupado.append(r)
	draw_line(q + Vector2(9, -20), Vector2(clampf(q.x, r.position.x, r.end.x), clampf(q.y - 20, r.position.y, r.end.y)), TINTA, 2, true)
	draw_rect(r.grow(2), TINTA if de_ahora else Color("8a6a42"))
	draw_rect(r, PAPEL if de_ahora else Color("e2cda2"))
	draw_multiline_string(letra, r.position + Vector2(10, 7 + letra.get_ascent(20)), texto, HORIZONTAL_ALIGNMENT_LEFT, ANCHO_NOTA, 20, 4, TINTA)
