class_name Cuaderno
extends Control
## El cuaderno del héroe, como un libro: portada con el nombre del juego, dos hojas a la vista y una pestaña por cada
## territorio ya pisado. Izquierda y derecha pasan la hoja; arriba y abajo cambian de territorio.

const LIBRO := Vector2(1560, 900)
const TAPA := Vector2(720, 900)
const CUERO := Color("5a2a1c")
const PAPEL := Color("f1e6c9")
const TINTA := Color("2a1a0a")
const GASTADA := Color("8a745c")
const ORO := Color("e0b45a")
const RENGLON := 36.0
const MARGEN := Vector2(62, 112)     ## de la hoja: a los lados y arriba
const ALTO_TEXTO := 700.0
## Las notas de antes de la 0.22 no decían dónde se tomaron: se deduce de quién habla, y lo demás va donde lo anterior.
const DE_QUIEN := {"Boca de la mina": "bosque", "Guarida": "bosque", "Mirar los trastos": "bosque", "Piedra del centinela": "bosque", "Poste del bosque": "bosque",
	"Poste torcido": "bosque", "La puerta de la Reina": "cripta", "Placa": "cripta", "Los de abajo": "hondo", "Farol del espejo": "mina",
	"Huesos con una nota": "mina", "Pedestal vacío": "mina", "Pie de la estatua": "mina", "Pie de la otra estatua": "mina", "Tablón clavado en la entrada": "mina",
	"Flotador de vidrio": "pantano", "Campamento abandonado": "pantano", "Cruz de palo": "pantano", "El islote": "pantano", "La campana de Juncal": "pantano",
	"Mojón de la calzada": "pantano", "Poste del embarcadero": "pantano", "Pretil de la torre": "pantano", "Ubalda, la Regidora": "pantano",
	"Lápida": "cementerio", "Poste del camino": "robleda", "Tumba sin nombre": "cementerio", "Verja de la cripta": "cementerio", "Bruno": "robleda", "Rosa, la del puesto": "robleda"}

static var _visto := false           ## la portada solo sale sola la primera vez

var zonas: Array[String] = []        ## las pestañas, en el orden en que se pisaron
var zona := ""                       ## la abierta; "" es la portada
var pagina := 0                      ## la hoja de la izquierda
var _hojas := {}                     ## zona: [[Label...] por página]
var _tapa := Control.new()
var _abierto := Control.new()
var _lados: Array[Control] = []
var _pestanas := {}
var _titulo := Label.new()
var _pies: Array[Label] = []
var _ayuda := Label.new()
var _letra: Font = load("res://arte/letra/cinzel-700.woff2")
var _gira: Tween


func _ready() -> void:
	custom_minimum_size = LIBRO + Vector2(170, 50)
	_repartir()
	for c: Control in [_abierto, _tapa]:
		add_child(c)
	_hacer_tapa()
	_hacer_libro()
	_ayuda.position = Vector2(0, LIBRO.y + 14)
	_ayuda.size = Vector2(LIBRO.x, 34)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.add_theme_font_size_override("font_size", 22)
	add_child(_ayuda)
	Controles.cambiados.connect(_ayudar)
	var aqui := String(Juego.zona.territorio()) if Juego.zona is ZonaMapa else ""
	ir(aqui if _visto and aqui in zonas else "")
	_visto = true


# ---- Qué se lee --------------------------------------------------------------------------------------------

func _repartir() -> void:
	var notas := {}
	var donde := "robleda"
	for n: Dictionary in Partida.notas:
		donde = n.get("zona", DE_QUIEN.get(n.quien, donde))
		if donde not in notas:
			notas[donde] = []
		notas[donde].append(n)
	for z: String in Partida.mapas.keys() + notas.keys():
		if z not in zonas and MapaDibujado.NOMBRES.has(z):
			zonas.append(z)
	for z in zonas:
		_hojas[z] = _paginar(notas.get(z, []))


## Lo de esta vida, en el orden en que pasó; detrás, lo de las otras que no se haya repetido.
func _paginar(notas: Array) -> Array:
	var textos := []
	var dichas := {}
	for actual: bool in [true, false]:
		var primera := true
		for n: Dictionary in notas:
			var clave: String = n.quien + n.texto
			if (int(n.vida) == Partida.vida) != actual or dichas.has(clave):
				continue
			dichas[clave] = true
			if not actual and primera:
				textos.append(_linea("De otras vidas", Color("7a3a12"), true))
				primera = false
			var t := Controles.en_texto(n.texto)
			if n.quien != "":
				t = "%s: %s" % [n.quien, t if t.begins_with("«") else "«%s»" % t]
			textos.append(_linea(t, TINTA if actual else GASTADA))
	if textos.is_empty():
		textos.append(_linea("Aún no has apuntado nada de este sitio.", GASTADA))
	var paginas := [[]]
	var y := 0.0
	for l: Label in textos:
		var alto := ceilf(l.get_meta(&"alto") / RENGLON) * RENGLON
		if y + alto > ALTO_TEXTO and y > 0.0:
			paginas.append([])
			y = 0.0
		l.position = Vector2(MARGEN.x, MARGEN.y + y)
		paginas[-1].append(l)
		y += alto + RENGLON
	return paginas


func _linea(texto: String, color: Color, titulo := false) -> Label:
	var l := Label.new()
	var letra := _letra if titulo else get_theme_default_font()
	var tam := 24
	var ancho := LIBRO.x / 2 - MARGEN.x * 2
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", letra)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	var renglones := roundi(letra.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, ancho, tam).y / letra.get_height(tam))
	l.add_theme_constant_override("line_spacing", int(RENGLON - letra.get_height(tam)))
	l.size = Vector2(ancho, renglones * RENGLON)
	l.set_meta(&"alto", renglones * RENGLON)
	return l


# ---- El libro ----------------------------------------------------------------------------------------------

static func _forma(fondo: Color, borde: Color, grosor: int, radio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.set_corner_radius_all(radio)
	return s


func _hacer_tapa() -> void:
	_tapa.size = TAPA
	_tapa.position = Vector2((LIBRO.x - TAPA.x) / 2, 0)
	_tapa.pivot_offset = Vector2(0, TAPA.y / 2)
	_tapa.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_abrir_libro())
	var cuero := _forma(CUERO, CUERO.darkened(0.45), 6, 16)
	cuero.shadow_color = Color(0, 0, 0, 0.5)
	cuero.shadow_size = 24
	var marco := _forma(Color.TRANSPARENT, ORO, 3, 8)
	var fino := _forma(Color.TRANSPARENT, Color(ORO, 0.55), 1, 4)
	_tapa.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, TAPA)
		_tapa.draw_style_box(_forma(PAPEL.darkened(0.12), PAPEL.darkened(0.35), 2, 6), Rect2(20, 10, TAPA.x - 8, TAPA.y - 4)) # el canto de las hojas
		_tapa.draw_style_box(cuero, r)
		for i in 60: # el grano del cuero
			_tapa.draw_circle(Vector2(fposmod(i * 197.3, TAPA.x - 40) + 20, fposmod(i * 331.7, TAPA.y - 40) + 20), 1.5 + i % 4, Color(0, 0, 0, 0.09))
		_tapa.draw_rect(Rect2(6, 6, 52, TAPA.y - 12), CUERO.darkened(0.28)) # el lomo
		for y: float in [120, 300, 600, 780]:
			_tapa.draw_line(Vector2(8, y), Vector2(56, y), Color(ORO, 0.7), 4)
		_tapa.draw_style_box(marco, Rect2(86, 40, TAPA.x - 124, TAPA.y - 80))
		_tapa.draw_style_box(fino, Rect2(98, 52, TAPA.x - 148, TAPA.y - 104))
		for p: Vector2 in [Vector2(86, 40), Vector2(TAPA.x - 38, 40), Vector2(86, TAPA.y - 40), Vector2(TAPA.x - 38, TAPA.y - 40)]:
			_tapa.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -20), p + Vector2(20, 0), p + Vector2(0, 20), p + Vector2(-20, 0)]), ORO)
		# un ojo: nada es lo que parece
		var c := Vector2((TAPA.x + 48) / 2, 570)
		var ojo := PackedVector2Array()
		for i in 41:
			var g := i * TAU / 40
			ojo.append(c + Vector2(cos(g) * 92, sin(g) * 44 * absf(sin(g))))
		_tapa.draw_polyline(ojo, ORO, 4, true)
		_tapa.draw_arc(c, 27, 0, TAU, 32, ORO, 4, true)
		_tapa.draw_circle(c, 11, ORO)
		for i in 9:
			var d := Vector2.from_angle(-PI + PI * (i + 1) / 10.0)
			_tapa.draw_line(c + d * Vector2(104, 64), c + d * Vector2(128, 88), Color(ORO, 0.8), 3, true))
	for a: Array in [["Nada es\nlo que\nparece", 74, 150.0, ORO], ["Cuaderno de " + Partida.nombre, 32, 740.0, Color("f0d9a8")]]:
		var l := Label.new()
		l.text = a[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(110, a[2])
		l.size.x = TAPA.x - 172
		l.add_theme_font_override("font", _letra)
		l.add_theme_font_size_override("font_size", a[1])
		l.add_theme_color_override("font_color", a[3])
		_tapa.add_child(l)


func _hacer_libro() -> void:
	_abierto.size = LIBRO
	_abierto.mouse_filter = MOUSE_FILTER_IGNORE
	var tapas := _forma(CUERO, CUERO.darkened(0.45), 5, 14)
	tapas.shadow_color = Color(0, 0, 0, 0.5)
	tapas.shadow_size = 24
	_abierto.draw.connect(func() -> void:
		_abierto.draw_style_box(tapas, Rect2(Vector2(-16, -12), LIBRO + Vector2(32, 24))))
	# las pestañas asoman por la derecha, por debajo de las hojas
	for i in zonas.size():
		var z := zonas[i]
		var b := Button.new()
		b.text = MapaDibujado.NOMBRES[z]
		b.focus_mode = FOCUS_NONE
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_theme_font_size_override("font_size", 18)
		b.position.y = 40 + i * 100
		b.pressed.connect(ir.bind(z))
		_abierto.add_child(b)
		_pestanas[z] = b
	for lado in 2:
		var h := Control.new()
		h.size = Vector2(LIBRO.x / 2, LIBRO.y)
		h.position.x = lado * LIBRO.x / 2
		h.pivot_offset = Vector2(0.0 if lado else h.size.x, 0)
		h.clip_contents = true
		h.draw.connect(_pintar_hoja.bind(h, lado))
		h.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				pasar(1 if lado else -1))
		_abierto.add_child(h)
		_lados.append(h)
		var pie := Label.new()
		pie.position = Vector2(0, LIBRO.y - 54)
		pie.size.x = h.size.x
		pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pie.add_theme_font_size_override("font_size", 19)
		pie.add_theme_color_override("font_color", GASTADA)
		pie.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		h.add_child(pie)
		_pies.append(pie)
	_titulo.position = Vector2(MARGEN.x, 38)
	_titulo.add_theme_font_override("font", _letra)
	_titulo.add_theme_font_size_override("font_size", 34)
	_titulo.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_lados[0].add_child(_titulo)


func _pintar_hoja(h: Control, lado: int) -> void:
	h.draw_rect(Rect2(Vector2.ZERO, h.size), PAPEL)
	for i in 20:
		var y := MARGEN.y + RENGLON * (i + 0.9)
		h.draw_line(Vector2(MARGEN.x - 14, y), Vector2(h.size.x - MARGEN.x + 14, y), Color(0.35, 0.45, 0.6, 0.16), 1.5)
	var tinta: Color = MapaDibujado.COLORES.get(zona, GASTADA)
	if lado == 0:
		h.draw_line(Vector2(MARGEN.x, 92), Vector2(h.size.x - MARGEN.x, 92), Color(tinta, 0.7), 3)
	for i in 34: # la sombra del pliegue
		var x := h.size.x - i - 1.0 if lado == 0 else float(i)
		h.draw_line(Vector2(x, 0), Vector2(x, h.size.y), Color(0.25, 0.14, 0.05, 0.3 * pow(1.0 - i / 34.0, 2)), 1.0)
	for i in 4: # las hojas de debajo
		var x := 1.0 + i * 3 if lado == 0 else h.size.x - 1.0 - i * 3
		h.draw_line(Vector2(x, 0), Vector2(x, h.size.y), Color(0.35, 0.22, 0.1, 0.25), 1.0)


# ---- Pasar hojas ---------------------------------------------------------------------------------------------

func ir(a: String, en := 0) -> void:
	var salta := zona != a
	zona = a
	_tapa.visible = a == ""
	_abierto.visible = a != ""
	if a != "":
		pagina = clampi(en, 0, _hojas[a].size() - 1) / 2 * 2
		_mostrar()
	if salta and is_inside_tree():
		Sonido.tocar("pagina")
	_ayudar()


func _abrir_libro() -> void:
	if zonas.is_empty():
		return
	var aqui := String(Juego.zona.territorio()) if Juego.zona is ZonaMapa else ""
	ir(aqui if aqui in zonas else zonas[0])


## Pasa la hoja; en la última de un territorio, sigue el siguiente, y antes de la primera está la portada.
func pasar(hacia: int) -> void:
	if zona == "":
		if hacia > 0:
			_abrir_libro()
		return
	var i := zonas.find(zona)
	var n := pagina + hacia * 2
	if n < 0:
		ir(zonas[i - 1], 9999) if i > 0 else ir("")
	elif n >= _hojas[zona].size():
		if i == zonas.size() - 1:
			return
		ir(zonas[i + 1])
	else:
		ir(zona, n)
		Sonido.tocar("pagina")
	if zona != "":
		_animar(hacia)


func territorio(hacia: int) -> void:
	var i := zonas.find(zona) + hacia
	if i >= -1 and i < zonas.size():
		ir("" if i < 0 else zonas[i])


func _animar(hacia: int) -> void:
	if _gira:
		_gira.kill()
	for h in _lados:
		h.scale.x = 1.0
	var h := _lados[0 if hacia < 0 else 1]
	h.scale.x = 0.05
	_gira = create_tween()
	_gira.tween_property(h, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _mostrar() -> void:
	var hojas: Array = _hojas[zona]
	for z: String in _hojas: # todas las líneas siguen vivas: solo cambian de sitio
		for p: Array in _hojas[z]:
			for l: Label in p:
				if l.get_parent():
					l.get_parent().remove_child(l)
	_titulo.text = MapaDibujado.NOMBRES[zona]
	_titulo.add_theme_color_override("font_color", MapaDibujado.COLORES[zona].darkened(0.2))
	for lado in 2:
		var k := pagina + lado
		if k < hojas.size():
			for l: Label in hojas[k]:
				_lados[lado].add_child(l)
		_pies[lado].text = "%d de %d" % [k + 1, hojas.size()] if k < hojas.size() else ""
		_lados[lado].queue_redraw()
	for z: String in _pestanas:
		var b: Button = _pestanas[z]
		var suya := z == zona
		b.position.x = LIBRO.x - 30
		b.size = Vector2(196 if suya else 172, 82)
		var c: Color = MapaDibujado.COLORES[z]
		var s := _forma(c.lightened(0.08) if suya else c.darkened(0.25), ORO if suya else c.darkened(0.5), 3 if suya else 2, 10)
		s.content_margin_left = 36
		s.content_margin_right = 12
		for e: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, s)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _exit_tree() -> void:
	for z: String in _hojas:
		for p: Array in _hojas[z]:
			for l: Label in p:
				if not l.get_parent():
					l.queue_free()


func _ayudar() -> void:
	var cierra := Controles.volver()
	if zona == "":
		_ayuda.text = "%s · Abrir      %s · Cerrar" % [Controles.aceptar(), cierra]
	else:
		_ayuda.text = "%s · Pasar la hoja      %s · Otro territorio      %s · Cerrar" % (["Cruceta ← →", "Cruceta ↑ ↓", cierra] if Controles.con_mando else ["← →", "↑ ↓", cierra])


func _input(e: InputEvent) -> void:
	var hecho := true
	if e.is_action_pressed("ui_right"):
		pasar(1)
	elif e.is_action_pressed("ui_left"):
		pasar(-1)
	elif e.is_action_pressed("ui_down"):
		if zona == "":
			_abrir_libro()
		else:
			territorio(1)
	elif e.is_action_pressed("ui_up"):
		territorio(-1)
	elif e.is_action_pressed("ui_accept") and zona == "":
		_abrir_libro()
	else:
		hecho = false
	if hecho:
		get_viewport().set_input_as_handled()
