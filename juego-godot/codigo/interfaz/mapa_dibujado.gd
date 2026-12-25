class_name MapaDibujado
extends Control
## El mapa que se pinta solo al explorar: el mundo entero en un pergamino, con cada región a color en su sitio, tus plumas
## y dónde estás. Se acerca, se aleja y se arrastra. Lo que no se ha pisado está entre niebla: ni nombre ni forma.
## El pergamino lo dibuja herramientas/crear_mapamundi.py.
## Las miniaturas se hacen con herramientas/hornear_mapas.gd (entregar.sh las rehace en cada entrega).

const NOMBRES := {"robleda": "Robleda", "cementerio": "Cementerio", "bosque": "Bosque de las Campanas", "cripta": "La cripta", "mina": "Mina del Espejo",
	"jardin": "Jardín de los Setos", "salas": "Las Salas Calladas",
	"pantano": "Pantano de Juncal", "hondo": "Lo hondo"}
## Sitios que se marcan solos al descubrirlos: bandera que los enseña, bandera de hecho, nombre y dónde está su entrada.
const SITIOS := {"mina": [["reto_visto", "cofre_vertigo2", "Paso del Vértigo", Vector3(55, 4.2, 52)]]}
## El color de cada región: su título y el marco de su estampa.
const COLORES := {"robleda": Color("b0452a"), "cementerio": Color("6a5a7c"), "bosque": Color("3f7a2c"), "cripta": Color("7a3f8c"), "mina": Color("2a6a9c"),
	"jardin": Color("5f8f2a"), "salas": Color("4a4f9c"),
	"pantano": Color("5a6b2a"), "hondo": Color("2f7a72")}
## La miniatura se mira desde arriba, un poco inclinada: x va recto; z y la altura se juntan en la vertical.
const VISTA := 0.96                                 ## radianes sobre el horizonte
const S := 0.8191915683                             ## sin(VISTA)
const C := 0.5735199861                             ## cos(VISTA)
const ARRIBA := 7.0                                 ## metros de altura que caben por encima del borde norte
## El pergamino, en metros (x, z), y dónde cae en él el punto (0, 0) de cada región. Casan con las salidas de codigo/zonas:
## Robleda al oeste, el bosque a su derecha, la mina encima y el jardín y el pantano debajo. Una región nueva se añade aquí.
const MUNDO := Rect2(-170, -330, 1000, 760)
const ORIGEN := {"robleda": Vector2(0, 0), "cementerio": Vector2(0, 41), "bosque": Vector2(80, -44), "mina": Vector2(152, -124), "jardin": Vector2(72, 77),
	"pantano": Vector2(142, 84), "cripta": Vector2(-28.5, 37), "salas": Vector2(-104, 31), "hondo": Vector2(66, 96)}
## Debajo de otras: se miran levantando lo de arriba.
const HONDAS := ["cripta", "salas", "hondo"]
## Caminos entre regiones: por dónde se sale de una y se entra en la otra.
const CAMINOS := [["robleda", Vector2(0, 47), "cementerio", Vector2(0, 13)], ["robleda", Vector2(63, 6), "bosque", Vector2(-3, 50)], ["bosque", Vector2(118, 5), "mina", Vector2(46, 60)],
	["bosque", Vector2(40, 101), "jardin", Vector2(22.5, -7)], ["bosque", Vector2(100, 101), "pantano", Vector2(60, 1)],
	["cripta", Vector2(34, -4.5), "mina", Vector2(-4, 40)]]
const CERCA := 22.0                                 ## puntos por metro, lo más que se acerca
const CON_NOTAS := 2.6                              ## por debajo, de las plumas solo se ve la pluma
const CON_NOMBRE := 5.0                             ## por debajo, cada región lleva su nombre encima
const PAPEL := Color("f4e8cc")
const TINTA := Color("2a1a0a")
const ANCHO_NOTA := 300.0

var titulo: Label
var avance: ProgressBar             ## cuánto lleva hecho de la región que se mira, o del mundo entero
var zonas := []
var _i := 0
var _pergamino := TextureRect.new()
var _niebla := ColorRect.new()
var _bruma := ShaderMaterial.new()
var _hojas := {}                  ## región -> su miniatura
var _estampas := {}
var _centro := Vector2.ZERO       ## qué punto del papel está en medio, en metros
var _escala := 0.0                ## puntos por metro
var _va_centro := Vector2.ZERO
var _va_escala := 0.0
var _hondo := false               ## se mira lo de debajo
var _arrastra := false
var _tiempo := 0.0


## Tamaño de la miniatura de una zona, en metros de papel.
static func lienzo(marco: Rect2) -> Vector2:
	return Vector2(marco.size.x, marco.size.y * S + ARRIBA * C)


## Dónde cae un punto del mundo en la miniatura, en metros de papel.
static func en_papel(p: Vector3, marco: Rect2) -> Vector2:
	return Vector2(p.x - marco.position.x, (p.z - marco.position.y) * S + (ARRIBA - p.y) * C)


## Lo mismo, en el papel del mundo entero.
static func en_mundo(z: String, x: float, zeta: float, alto := 0.0) -> Vector2:
	var o: Vector2 = ORIGEN.get(z, Vector2.ZERO)
	return Vector2(o.x + x - MUNDO.position.x, (o.y + zeta - MUNDO.position.y) * S - alto * C)


static func _papel() -> Vector2:
	return Vector2(MUNDO.size.x, MUNDO.size.y * S)


static func _marco_de(z: String) -> Rect2:
	var d: Dictionary = Partida.mapas[z]
	return Rect2(d.x, d.z, d.ancho, d.fondo)


## La hoja de una región dentro del papel del mundo.
static func _sitio_de(z: String) -> Rect2:
	var m := _marco_de(z)
	return Rect2(en_mundo(z, m.position.x, m.position.y, ARRIBA), lienzo(m))


func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = CURSOR_DRAG
	_pergamino.texture = _cargar("mundo", ".webp")
	_pergamino.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bruma.shader = load("res://sombreadores/niebla_mapa.gdshader")
	_bruma.set_shader_parameter(&"metros", _papel())
	_niebla.material = _bruma
	for c: Control in [_pergamino, _niebla]:
		c.show_behind_parent = true
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
	_pergamino.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resized.connect(_encajar)


func empezar() -> void:
	zonas = Partida.mapas.keys().filter(func(z: String) -> bool: return ORIGEN.has(z))
	var claros: Array[Vector4] = []
	for z: String in zonas:
		var r := _sitio_de(z)
		if z not in HONDAS:
			claros.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		_hojas[z] = hoja(z)
		add_child(_hojas[z])
	_bruma.set_shader_parameter(&"cuantos", claros.size())
	while claros.size() < 8:
		claros.append(Vector4.ZERO)
	_bruma.set_shader_parameter(&"claros", claros)
	_i = maxi(0, zonas.find(String(Juego.zona.territorio())))
	cambiar(0)
	_encajar()


## Lo visto de una región, a color; lo de otra vida, en sepia. La usa también el minimapa.
static func hoja(z: String) -> TextureRect:
	var tinta := ShaderMaterial.new()
	tinta.shader = load("res://sombreadores/mapa.gdshader")
	tinta.set_shader_parameter(&"celdas", _cargar(z, "_celdas.png"))
	tinta.set_shader_parameter(&"metros", lienzo(_marco_de(z)))
	tinta.set_shader_parameter(&"visto", lo_visto(z))
	var h := TextureRect.new()
	h.texture = _cargar(z, ".webp")
	h.material = tinta
	h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	h.show_behind_parent = true
	h.mouse_filter = MOUSE_FILTER_IGNORE
	return h


## Las casillas ya pisadas, como imagen: 0 nada, 1 en otra vida, 2 en esta.
static func lo_visto(z: String) -> ImageTexture:
	var d: Dictionary = Partida.mapas[z]
	var w := int(ceil(d.ancho / float(d.celda)))
	var datos: PackedByteArray = d.visto.to_ascii_buffer()
	for n in datos.size():
		datos[n] -= 48
	return ImageTexture.create_from_image(Image.create_from_data(w, datos.size() / w, false, Image.FORMAT_R8, datos))


# ---- Moverse por él ------------------------------------------------------------------------------------------

func _lejos() -> float:
	return minf(size.x / _papel().x, size.y / _papel().y)


## Enseña el mundo entero; si ya se ve entero, vuelve a la región.
func mundo() -> void:
	if _va_escala > _lejos() * 1.05:
		_va_escala = _lejos()
		_va_centro = _papel() / 2.0
		_nombrar()
	else:
		cambiar(0)


## Acerca (más de 1) o aleja, sin mover lo que hay en `donde`.
func acercar(cuanto: float, donde: Vector2) -> void:
	var antes := _va_escala
	_va_escala = clampf(antes * cuanto, _lejos(), CERCA)
	_va_centro += (donde - size / 2.0) * (1.0 / antes - 1.0 / _va_escala)
	_sujetar()


func _mover(puntos: Vector2) -> void:
	_va_centro -= puntos / _va_escala
	_sujetar()


## El papel no se sale de la vista, y manda la región que queda en medio.
func _sujetar() -> void:
	var medio := (size / 2.0 / _va_escala).min(_papel() / 2.0)
	_va_centro = _va_centro.clamp(medio, _papel() - medio)
	var gana := INF
	for n in zonas.size():
		if (zonas[n] in HONDAS) != _hondo and zonas[n] != "mina":
			continue
		var r := _sitio_de(zonas[n])
		var lejos := _va_centro.distance_to(_va_centro.clamp(r.position, r.end)) + _va_centro.distance_to(r.get_center()) * 0.01
		if lejos < gana:
			gana = lejos
			_i = n
	_nombrar()
	_marcar()


## Qué se pulsa, para la línea de ayuda de los menús.
static func ayuda() -> String:
	return "Gatillos · Acercar y alejar   Palanca · Mover   Cruceta · Otra región   %s · El mundo   %s · Cerrar" % [Controles.nombre_de("b:3"), Controles.volver()] if Controles.con_mando \
		else "Rueda · Acercar y alejar     Arrastrar · Mover     %s · Cerrar" % Controles.volver()


func _nombrar() -> void:
	var todo := _va_escala < CON_NOMBRE * 0.5
	titulo.text = "El mundo" if todo else NOMBRES.get(zonas[_i], zonas[_i])
	titulo.add_theme_color_override("font_color", Color("7a3a12") if todo else color(zonas[_i]))
	if avance:
		var k := Avance.ciento(Avance.total() if todo else Avance.de(zonas[_i]))
		avance.value = k
		avance.get_child(0).text = ("Aventura: %d %%" if todo else "Avance: %d %%") % k
		avance.get_theme_stylebox("fill").bg_color = Color("a8561c") if todo else color(zonas[_i])


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			acercar(1.2, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			acercar(1.0 / 1.2, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_arrastra = e.pressed
		else:
			return
		accept_event()
	elif e is InputEventMouseMotion and _arrastra:
		_mover(e.relative)
		_centro = _va_centro
		accept_event()


func _process(delta: float) -> void:
	var real := delta / maxf(0.001, Engine.time_scale)
	_tiempo += real
	_bruma.set_shader_parameter(&"quieta", _tiempo)
	if zonas.is_empty():
		return
	var va := Input.get_vector("izquierda", "derecha", "arriba", "abajo")
	if va != Vector2.ZERO:
		_mover(-va * 900.0 * real)
	var z := Input.get_axis("mirar_abajo", "mirar_arriba") + Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if absf(z) > 0.15:
		acercar(exp(z * 1.8 * real), size / 2.0)
	var t := 1.0 - exp(-12.0 * real)
	_escala = exp(lerpf(log(_escala), log(_va_escala), t))
	_centro = _centro.lerp(_va_centro, t)
	_colocar()


func _encajar() -> void:
	if zonas.is_empty() or size.x < 10.0:
		return
	cambiar(0)
	_escala = _va_escala
	_centro = _va_centro
	_colocar()


## De metros de papel a puntos de la pantalla.
func _en_pantalla(p: Vector2) -> Vector2:
	return size / 2.0 + (p - _centro) * _escala


func _colocar() -> void:
	for c: Control in [_pergamino, _niebla]:
		c.position = _en_pantalla(Vector2.ZERO)
		c.size = _papel() * _escala
	_pergamino.modulate = Color(0.50, 0.44, 0.46) if _hondo else Color.WHITE
	_niebla.visible = not _hondo
	for z: String in _hojas:
		var r := _sitio_de(z)
		var h: TextureRect = _hojas[z]
		h.position = _en_pantalla(r.position)
		h.size = r.size * _escala
		var suya := (z in HONDAS) == _hondo or z == "mina"
		h.visible = suya or _hondo
		h.material.set_shader_parameter(&"fuerza", 1.0 if suya else 0.16)
	queue_redraw()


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
		letrero.text = "%s\n%d %%" % [NOMBRES.get(z, z), Avance.ciento(Avance.de(z))]
		letrero.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letrero.add_theme_font_size_override("font_size", 18 if alto > 110.0 else 15)
		letrero.add_theme_constant_override("line_spacing", -4)
		letrero.grow_vertical = GROW_DIRECTION_BEGIN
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
	if _hondo != (z in HONDAS): # lo de abajo se pinta encima de la sombra de lo de arriba
		_hondo = z in HONDAS
		for h: String in _hojas:
			if (h in HONDAS) == _hondo:
				_hojas[h].move_to_front()
	var r := _sitio_de(z)
	_va_escala = clampf(minf(size.x / r.size.x, size.y / r.size.y) * 0.96, _lejos(), CERCA)
	_va_centro = r.get_center()
	if _escala <= 0.0:
		_escala = _va_escala
		_centro = _va_centro
	_nombrar()
	_marcar()


func _draw() -> void:
	if zonas.is_empty() or _escala <= 0.0:
		return
	for c: Array in CAMINOS:
		if (c[0] in HONDAS) == _hondo and c[0] in zonas and c[2] in zonas:
			_camino(_en_pantalla(en_mundo(c[0], c[1].x, c[1].y)), _en_pantalla(en_mundo(c[2], c[3].x, c[3].y)))
	var vistas := zonas.filter(func(z: String) -> bool: return (z in HONDAS) == _hondo or z == "mina")
	var ocupado: Array[Rect2] = []
	var mias := Partida.plumas.filter(func(p: Dictionary) -> bool: return p.zona in vistas)
	var sitios := mias.map(func(p: Dictionary) -> Vector2: return _en_pantalla(en_mundo(p.zona, p.x, p.z, p.y)))
	for q: Vector2 in sitios:
		ocupado.append(Rect2(q + Vector2(-6, -44), Vector2(30, 48)))
	if _escala > CON_NOTAS:
		for n in mias.size():
			if mias[n].texto != "" and Rect2(Vector2.ZERO, size).has_point(sitios[n]):
				_nota(sitios[n], mias[n].texto, int(mias[n].vida) == Partida.vida, ocupado)
	for n in mias.size():
		_pluma(sitios[n], int(mias[n].vida) == Partida.vida)
	var rotulos: Array[Rect2] = []
	for z: String in vistas:
		for s: Array in SITIOS.get(z, []):
			if Partida.bandera(s[0]) and _escala > CON_NOTAS:
				_sitio(_en_pantalla(en_mundo(z, s[3].x, s[3].z, s[3].y)), s[2], Partida.bandera(s[1]))
		if _escala < CON_NOMBRE:
			var r := _sitio_de(z)
			_rotulo(_en_pantalla(r.position), r.size * _escala, NOMBRES[z], color(z), rotulos)
	var aqui := String(Juego.zona.territorio())
	if aqui in vistas and not Juego.zona.fuera:
		var p := Juego.heroe.global_position
		var q := _en_pantalla(en_mundo(aqui, p.x, p.z, p.y))
		draw_circle(q, 13, TINTA)
		draw_circle(q, 11, PAPEL)
		draw_circle(q, 7, Color("d8281c"))
	_regla()


func _camino(a: Vector2, b: Vector2) -> void:
	var paso := maxf(8.0, _escala * 3.0)
	var n := int(a.distance_to(b) / paso)
	for i in n:
		if i % 2 == 0:
			draw_line(a.lerp(b, i / float(n)), a.lerp(b, (i + 1.0) / n), Color("863c1c"), clampf(_escala * 0.8, 3.0, 9.0))


## El nombre de una región: encima, debajo o a un lado, donde no tape a otro.
func _rotulo(o: Vector2, tam: Vector2, texto: String, c: Color, ocupado: Array[Rect2]) -> void:
	var letra := get_theme_default_font()
	var t := letra.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	var medio := o.x + (tam.x - t.x) / 2.0
	var r := Rect2()
	for p: Vector2 in [Vector2(medio, o.y - t.y + 4), Vector2(medio, o.y + tam.y - 4), Vector2(o.x + tam.x - 6, o.y + tam.y * 0.4), Vector2(o.x - t.x + 6, o.y + tam.y * 0.4), Vector2(medio, o.y + tam.y * 0.4)]:
		r = Rect2(p.floor(), t)
		if not ocupado.any(func(x: Rect2) -> bool: return x.grow(4).intersects(r)):
			break
	ocupado.append(r)
	var base := r.position + Vector2(0, letra.get_ascent(20))
	draw_string_outline(letra, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 10, PAPEL)
	draw_string(letra, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c.darkened(0.35))


## Para hacerse una idea del tamaño: una raya que mide siempre un número redondo de pasos.
func _regla() -> void:
	var pasos := 10
	for n: int in [20, 50, 100, 200]:
		if n * _escala < 260.0:
			pasos = n
	var ancho := pasos * _escala
	var o := size.min(_en_pantalla(_papel()) - Vector2(24, 18)) - Vector2(ancho + 34, 34) # siempre sobre el papel
	var letra := get_theme_default_font()
	draw_rect(Rect2(o - Vector2(14, 34), Vector2(ancho + 28, 52)), Color(PAPEL, 0.88))
	for i in 4:
		draw_rect(Rect2(o + Vector2(ancho * i / 4.0, 0), Vector2(ancho / 4.0, 8)), TINTA if i % 2 == 0 else PAPEL)
	draw_rect(Rect2(o, Vector2(ancho, 8)), TINTA, false, 2)
	draw_string(letra, o - Vector2(0, 9), "%d pasos" % pasos, HORIZONTAL_ALIGNMENT_CENTER, ancho, 18, TINTA)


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
