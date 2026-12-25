class_name PanelAspecto
extends HBoxContainer
## Elegir cómo es el héroe: a la izquierda se ve entero y se le da la vuelta; a la derecha, cuerpo y colores.
## No toca la partida: deja lo elegido en `aspecto`.

const VISTA := Vector2i(560, 700)
const MUESTRA := 66
const ORO := Color(1, 0.83, 0.42)

var aspecto := {}
var _sala := SubViewport.new()
var _cuerpo: CuerpoHeroe
var _botones := {}                 ## parte -> {id: botón}
var _nombres := {}                 ## parte -> letrero con lo elegido
var _gira := 0.35
var _sola := true                  ## da vueltas ella sola hasta que alguien la gira
var _gesto := 0.0                  ## lo que falta para volver a quedarse quieto


func _ready() -> void:
	add_theme_constant_override("separation", 44)
	add_child(_vista())
	_meter_cuerpo()
	var der := VBoxContainer.new()
	der.size_flags_horizontal = SIZE_EXPAND_FILL
	der.alignment = BoxContainer.ALIGNMENT_CENTER
	der.add_theme_constant_override("separation", 10)
	add_child(der)
	for parte: String in Aspecto.PARTES:
		var titulo := Label.new()
		titulo.add_theme_font_size_override("font_size", 26)
		titulo.add_theme_color_override("font_color", ORO)
		_nombres[parte] = titulo
		der.add_child(titulo)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		der.add_child(fila)
		_botones[parte] = {}
		for o: Array in Aspecto.PARTES[parte].hay:
			var b := _muestra(parte, o)
			_botones[parte][o[0]] = b
			fila.add_child(b)
	if Partida.traje != "viaje" and Juego.modo != Juego.Modo.PORTADA:
		var l := Label.new()
		l.text = "El color de la camisa se ve con la ropa de viaje."
		l.add_theme_font_size_override("font_size", 22)
		der.add_child(l)
	_poner()


func enfocar() -> void:
	_botones.cuerpo[Aspecto.elegido(aspecto, "cuerpo")[0]].grab_focus()


func al_azar() -> void:
	for parte: String in Aspecto.PARTES:
		aspecto[parte] = Aspecto.PARTES[parte].hay.pick_random()[0]
	_poner()
	_lucirse()


func _elegir(parte: String, id: String) -> void:
	var otro: bool = Aspecto.elegido(aspecto, parte)[0] != id
	aspecto[parte] = id
	_poner()
	if parte == "cuerpo" and otro:
		_lucirse()


func _poner() -> void:
	Aspecto.dar_cuerpo(_cuerpo, aspecto)
	Aspecto.tenir(_cuerpo, aspecto)
	for parte: String in _botones:
		var o := Aspecto.elegido(aspecto, parte)
		_nombres[parte].text = "%s: %s" % [Aspecto.PARTES[parte].nombre, o[1].to_lower()]
		for id: String in _botones[parte]:
			_botones[parte][id].get_node("Puesto").visible = id == o[0]


## Un tajo al aire, para verlo moverse.
func _lucirse() -> void:
	_gesto = _cuerpo.reproducir("golpe")


# ---- El héroe ------------------------------------------------------------------------------------------------

func _vista() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var marco := SubViewportContainer.new()
	marco.custom_minimum_size = VISTA
	marco.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_girar(e.relative.x * 0.011))
	v.add_child(marco)
	var sala := _sala
	sala.size = VISTA
	sala.own_world_3d = true
	sala.msaa_3d = Viewport.MSAA_4X
	marco.add_child(sala)
	var aire := WorldEnvironment.new()
	aire.environment = Environment.new()
	aire.environment.background_mode = Environment.BG_COLOR
	aire.environment.background_color = Color(0.17, 0.14, 0.20)
	aire.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.environment.ambient_light_color = Color(0.72, 0.70, 0.82)
	aire.environment.ambient_light_energy = 0.62
	sala.add_child(aire)
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.7, 0.5, 0)
	luz.light_energy = 1.15
	luz.shadow_enabled = true
	sala.add_child(luz)
	var peana := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.72
	disco.bottom_radius = 0.80
	disco.height = 0.12
	peana.mesh = disco
	peana.position.y = -0.06
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.36, 0.32, 0.36)
	peana.material_override = piedra
	sala.add_child(peana)
	var cam := Camera3D.new()
	cam.fov = 26
	cam.position = Vector3(0, 1.45, 5.1)
	sala.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.96, 0))
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 20)
	v.add_child(fila)
	for lado: Array in [["◀", -PI / 4], ["▶", PI / 4]]:
		var b := Button.new()
		b.text = lado[0]
		b.tooltip_text = "Girar"
		b.pressed.connect(_girar.bind(lado[1]))
		fila.add_child(b)
	return v


## Cuando la vista ya está en pantalla: antes, el cuerpo no tiene huesos ni capa.
func _meter_cuerpo() -> void:
	_cuerpo = load("res://escenas/personajes/cuerpo_heroe.tscn").instantiate()
	_sala.add_child(_cuerpo)
	# el material es el mismo que lleva el héroe en el mundo: aquí se usa una copia
	_cuerpo.malla.material_override = _cuerpo.malla.material_override.duplicate()
	_cuerpo.malla.material_override.next_pass = _cuerpo.malla.material_override.next_pass.duplicate()
	_cuerpo.malla.material_override.next_pass.next_pass = null # sin la silueta azul: aquí no hay muros
	_cuerpo.malla.material_override.set_shader_parameter(&"color_ribete", Trajes.RIBETE)
	for m: ShaderMaterial in [_cuerpo.malla.material_override, _cuerpo.malla.material_override.next_pass]:
		m.set_shader_parameter(&"capucha", false)
		m.set_shader_parameter(&"sin_hombrera", false)
		m.set_shader_parameter(&"dos_hombreras", false)
	_cuerpo.capa.material_override = _cuerpo.capa.material_override.duplicate()
	_cuerpo.capa.material_override.set_shader_parameter(&"color_tela", Color.BLACK)
	_cuerpo.capa.material_override.set_shader_parameter(&"jirones", 0.0)
	_cuerpo.reproducir("quieto")


func _girar(cuanto: float) -> void:
	_sola = false
	_gira += cuanto


func _process(delta: float) -> void:
	if _sola:
		_gira += delta * 0.35
	_cuerpo.rotation.y = lerp_angle(_cuerpo.rotation.y, _gira, 1.0 - exp(-12.0 * delta))
	if _gesto > 0.0:
		_gesto -= delta
		if _gesto <= 0.0:
			_cuerpo.reproducir("quieto")
	_cuerpo.seguir(delta)


# ---- Botones -------------------------------------------------------------------------------------------------

func _muestra(parte: String, o: Array) -> Button:
	var b := Button.new()
	b.name = "%s_%s" % [parte, o[0]]
	b.tooltip_text = o[1]
	var color := Color(0.13, 0.10, 0.16)
	if parte == "cuerpo":
		b.text = o[1]
		b.custom_minimum_size = Vector2(210, MUESTRA)
	else:
		b.custom_minimum_size = Vector2.ONE * MUESTRA
		color = o[2] if o.size() > 2 else Aspecto.PARTES[parte].dibujado
	for como: String in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = color if como != "focus" else Color.TRANSPARENT
		s.border_color = Color(0.45, 0.34, 0.26) if como == "normal" else Color(1, 0.95, 0.85)
		s.set_border_width_all(2 if como == "normal" else 4)
		s.set_corner_radius_all(6)
		b.add_theme_stylebox_override(como, s)
	# lo elegido lleva un marco dorado por fuera, que no se confunde con lo señalado
	var marco := Panel.new()
	marco.name = "Puesto"
	marco.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	marco.offset_left = -5
	marco.offset_top = -5
	marco.offset_right = 5
	marco.offset_bottom = 5
	marco.mouse_filter = MOUSE_FILTER_IGNORE
	var oro := StyleBoxFlat.new()
	oro.draw_center = false
	oro.border_color = ORO
	oro.set_border_width_all(4)
	oro.set_corner_radius_all(9)
	marco.add_theme_stylebox_override("panel", oro)
	b.add_child(marco)
	b.pressed.connect(_elegir.bind(parte, o[0]))
	return b
