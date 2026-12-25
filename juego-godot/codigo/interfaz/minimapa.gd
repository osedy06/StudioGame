class_name Minimapa
extends Control
## El mapa pequeño de arriba a la derecha: el trozo de región que rodea al héroe, siempre con el norte arriba.
## Enseña lo mismo que el mapa grande, nunca más: solo lo ya pisado, y ni criaturas ni secretos. Se quita en Configuración.

const LADO := 226.0
const ESCALA := 6.0               ## puntos por metro
const AJUSTES := "user://minimapa.cfg"
const ORO := Color("ffd46b")

static var _si := -1              ## -1, sin leer todavía

var _dentro := Panel.new()        ## el redondel, que recorta lo que lleva dentro
var _marcas := Control.new()
var _hoja: TextureRect
var _zona: ZonaMapa
var _t := 0.0
var _salidas: Array[Node3D] = []
var _posadas: Array[Node3D] = []


static func puesto() -> bool:
	if _si < 0:
		var c := ConfigFile.new()
		c.load(AJUSTES)
		_si = int(c.get_value("minimapa", "puesto", true))
	return _si == 1


static func alternar() -> void:
	_si = 0 if puesto() else 1
	var c := ConfigFile.new()
	c.set_value("minimapa", "puesto", _si == 1)
	c.save(AJUSTES)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -LADO - 28
	offset_right = -28
	offset_top = 24
	offset_bottom = 24 + LADO
	var s := StyleBoxFlat.new()
	s.bg_color = Color("2b2119")
	s.set_corner_radius_all(int(LADO / 2))
	s.corner_detail = 24
	_dentro.add_theme_stylebox_override("panel", s)
	_dentro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dentro.clip_children = CLIP_CHILDREN_AND_DRAW
	_dentro.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_dentro)
	_marcas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_marcas.mouse_filter = MOUSE_FILTER_IGNORE
	_marcas.draw.connect(_dibujar)
	add_child(_marcas)
	visible = false


## Dentro de las casas y en las peleas grandes no sale.
func _toca() -> bool:
	return puesto() and Juego.en_mundo and is_instance_valid(Juego.heroe) and Juego.zona is ZonaMapa and Juego.zona.fuera == &"" \
		and MapaDibujado.ORIGEN.has(String(Juego.zona.id)) and not (Juego.en_pelea() and Juego.criatura.peso_camara >= 1.0)


func _process(delta: float) -> void:
	visible = _toca()
	if not visible:
		return
	_t -= delta
	if _zona != Juego.zona or not Partida.mapas.has(String(Juego.zona.id)): # al empezar otra partida, los mapas se vacían
		_cambiar()
	elif _t <= 0.0:
		_t = 0.4
		_zona.guardar_mapa()
		_hoja.material.set_shader_parameter(&"visto", MapaDibujado.lo_visto(_zona.id))
	_hoja.position = Vector2.ONE * LADO / 2 - _en_hoja(Juego.heroe.global_position)
	_marcas.queue_redraw()


func _cambiar() -> void:
	_zona = Juego.zona
	if _hoja:
		_hoja.queue_free()
	_zona.guardar_mapa()
	_hoja = MapaDibujado.hoja(_zona.id)
	_hoja.show_behind_parent = false
	_hoja.size = MapaDibujado.lienzo(MapaDibujado._marco_de(_zona.id)) * ESCALA
	_dentro.add_child(_hoja)
	_salidas.assign(_zona.find_children("*", "Salida", true, false))
	_posadas.assign(_zona.get_children().filter(func(n: Node) -> bool: return n is Pasos.Bajada and String(n.zona).begins_with("posada")))


func _en_hoja(p: Vector3) -> Vector2:
	return MapaDibujado.en_papel(p, MapaDibujado._marco_de(_zona.id)) * ESCALA


func _dibujar() -> void:
	if not is_instance_valid(_zona) or not _hoja:
		return
	var medio := Vector2.ONE * LADO / 2
	var radio := LADO / 2
	for n in _salidas: # por dónde se sale; si queda fuera, en el borde
		if is_instance_valid(n) and _zona.pisado(n.global_position):
			var d := _hoja.position + _en_hoja(n.global_position) - medio
			var q := medio + d.limit_length(radio - 13.0)
			var r := d.normalized()
			_rombo(q, r)
	for n in _posadas:
		if is_instance_valid(n) and _zona.pisado(n.global_position):
			_casita(_hoja.position + _en_hoja(n.global_position), medio, radio)
	for p: Dictionary in Partida.plumas:
		if p.zona == String(_zona.id):
			_punto(_hoja.position + _en_hoja(Vector3(p.x, p.y, p.z)), Color("3aa0f0"), 4.0, medio, radio)
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if v.visible and _zona.pisado(v.global_position):
			_punto(_hoja.position + _en_hoja(v.global_position), Color("f4e8cc"), 4.0, medio, radio)
	# el héroe: una flecha hacia donde mira, y la cuña de lo que ve la cámara
	var mira := Vector2.UP.rotated(-Juego.giro)
	_marcas.draw_colored_polygon(PackedVector2Array([medio, medio + mira.rotated(-0.5) * 52, medio + mira * 58, medio + mira.rotated(0.5) * 52]), Color(1, 0.95, 0.8, 0.17))
	var f := Vector2(sin(Juego.heroe.rumbo), cos(Juego.heroe.rumbo))
	var l := f.orthogonal()
	var flecha := PackedVector2Array([medio + f * 12, medio - f * 8 + l * 8, medio - f * 4, medio - f * 8 - l * 8])
	_marcas.draw_colored_polygon(flecha, Color("e0301f"))
	flecha.append(flecha[0])
	_marcas.draw_polyline(flecha, Color("fff3dc"), 2.0, true)
	# el marco
	_marcas.draw_arc(medio, radio - 1.0, 0, TAU, 96, Color("2a1a0a"), 9.0, true)
	_marcas.draw_arc(medio, radio - 1.0, 0, TAU, 96, Color("c9983f"), 4.0, true)
	var letra := get_theme_default_font()
	var arriba := Vector2(medio.x, 2)
	_marcas.draw_circle(arriba, 13, Color("2a1a0a"))
	_marcas.draw_string(letra, arriba + Vector2(-10, 7), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 19, ORO)


func _punto(q: Vector2, c: Color, r: float, medio: Vector2, radio: float) -> void:
	if q.distance_to(medio) < radio - 8.0:
		_marcas.draw_circle(q, r + 2.0, Color("2a1a0a"))
		_marcas.draw_circle(q, r, c)


func _rombo(q: Vector2, r: Vector2) -> void:
	var l := r.orthogonal()
	for k: Array in [[11.0, Color("2a1a0a")], [7.5, ORO]]:
		_marcas.draw_colored_polygon(PackedVector2Array([q + r * k[0], q - r * k[0] * 0.6 + l * k[0] * 0.8, q - r * k[0] * 0.6 - l * k[0] * 0.8]), k[1])


func _casita(q: Vector2, medio: Vector2, radio: float) -> void:
	if q.distance_to(medio) > radio - 14.0:
		return
	for k: Array in [[1.35, Color("2a1a0a")], [0.9, ORO]]:
		var t := PackedVector2Array()
		for v: Vector2 in [Vector2(0, -9), Vector2(9, -1), Vector2(6, -1), Vector2(6, 8), Vector2(-6, 8), Vector2(-6, -1), Vector2(-9, -1)]:
			t.append(q + v * k[0])
		_marcas.draw_colored_polygon(t, k[1])
