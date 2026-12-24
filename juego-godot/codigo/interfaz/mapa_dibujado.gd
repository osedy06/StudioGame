class_name MapaDibujado
extends Control
## El mapa que se dibuja solo al explorar. Enseña lo pisado, tus plumas y dónde estás. Nada más.

const NOMBRES := {"robleda": "Robleda", "bosque": "Bosque de las Campanas", "cripta": "La cripta", "mina": "Mina del Espejo", "jardin": "Jardín de los Setos", "salas": "Las Salas Calladas"}

var titulo: Label
var zonas := []
var _i := 0
var _tex: ImageTexture
var _marco := Rect2()
var _escala := 2.0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)


func empezar() -> void:
	zonas = Partida.mapas.keys()
	_i = maxi(0, zonas.find(String(Juego.zona.id)))
	cambiar(0)


func cambiar(paso: int) -> void:
	_i = posmod(_i + paso, zonas.size())
	var z: String = zonas[_i]
	titulo.text = NOMBRES.get(z, z)
	_tex = null
	var d: Dictionary = Partida.mapas[z]
	_marco = Rect2(d.x, d.z, d.ancho, d.fondo)
	var img := Image.load_from_file("user://mapa_%s.png" % z) if FileAccess.file_exists("user://mapa_%s.png" % z) else null
	if img:
		img.convert(Image.FORMAT_RGBA8)
		_nublar(img, d)
		_tex = ImageTexture.create_from_image(img)
	queue_redraw()


## Borra lo que no se ha visto y pone en sepia lo de otra vida. Los bordes quedan como tinta que se acaba.
func _nublar(img: Image, d: Dictionary) -> void:
	var c: int = d.celda
	var e := img.get_width() / float(d.ancho)
	var w := int(ceil(d.ancho / float(c)))
	for y in img.get_height():
		for x in img.get_width():
			var borde := (hash(Vector2i(x / 3, y / 3)) % 5 - 2) * 0.45
			var i := clampi(int((x / e + borde) / c), 0, w - 1)
			var j := int((y / e + borde) / c)
			var n := i + maxi(0, j) * w
			var v: String = d.visto[n] if n < d.visto.length() else "0"
			if v == "0":
				img.set_pixel(x, y, Color.TRANSPARENT)
			elif v == "1":
				var g := img.get_pixel(x, y).get_luminance()
				img.set_pixel(x, y, Color("e0c79a").darkened(0.35 * (1.0 - g)))


func _draw() -> void:
	if not _tex:
		return
	var tam := _tex.get_size()
	# siempre a tamaño entero (o medio): cada punto del mapa ocupa los mismos puntos de pantalla
	_escala = maxf(1.0, floorf(minf(size.x / tam.x, size.y / tam.y) * 2.0) / 2.0)
	var o := ((size - tam * _escala) / 2).floor()
	draw_texture_rect(_tex, Rect2(o, tam * _escala), false)
	var a := func(x: float, z: float) -> Vector2:
		return o + Vector2(x - _marco.position.x, z - _marco.position.y) / _marco.size * tam * _escala
	var letra := get_theme_default_font()
	for p: Dictionary in Partida.plumas:
		if p.zona != zonas[_i]:
			continue
		var q: Vector2 = a.call(p.x, p.z)
		var c := Color("2f7fb8") if int(p.vida) == Partida.vida else Color("9a7a4a")
		draw_line(q, q + Vector2(8, -22), Color("4a2a10"), 3)
		draw_colored_polygon([q + Vector2(6, -14), q + Vector2(3, -30), q + Vector2(16, -40), q + Vector2(15, -24)], c)
		if p.texto != "":
			draw_string_outline(letra, q + Vector2(20, -20), p.texto, HORIZONTAL_ALIGNMENT_LEFT, 420, 20, 8, Color("efe2c4"))
			draw_string(letra, q + Vector2(20, -20), p.texto, HORIZONTAL_ALIGNMENT_LEFT, 420, 20, Color("2a1a0a"))
	if zonas[_i] == String(Juego.zona.id):
		var h := Juego.heroe.global_position
		var q: Vector2 = a.call(h.x, h.z)
		draw_circle(q, 10, Color("efe2c4"))
		draw_circle(q, 7, Color("c0301c"))
