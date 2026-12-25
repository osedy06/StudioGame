extends CanvasLayer
## Todo lo que se ve por encima del juego: portada, corazones, mensajes, pausa, créditos y final.

signal empezar
signal repetir
signal salir
signal comenzar(nombre: String, motivo: int, aspecto: Dictionary)

var _aviso_t := 0.0
var _lleno: Texture2D = preload("res://arte/interfaz/corazon.png")
var _vacio: Texture2D = preload("res://arte/interfaz/corazon_vacio.png")
var _fin_t := 0.0

@onready var portada: Control = $Portada
@onready var juego: Control = $Juego
@onready var pausa: Control = $Pausa
@onready var creditos: Control = $Creditos
@onready var final: Control = $Final
@onready var mensaje: Label = $Juego/Mensaje

var paneles := Paneles.new()
var ajustes := PanelAjustes.new()
var _nueva := Button.new()
var _velo := ColorRect.new()
var _ayuda := Label.new()         ## qué se pulsa en los menús, abajo
var _seguro := false
var _monedas := HBoxContainer.new()
var _cuantas := Label.new()
var minimapa := Minimapa.new()
var _aguante := ColorRect.new()
var _aguante_lleno := ColorRect.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	$Portada/Caja/Empezar.pressed.connect(func() -> void: empezar.emit())
	$Portada/Caja/Creditos.pressed.connect(_ver_creditos)
	$Pausa/Caja/Seguir.pressed.connect(alternar_pausa)
	_boton_inventario = $Pausa/Caja/Seguir.duplicate(0)
	_boton_inventario.name = "Inventario"
	_boton_inventario.text = "Inventario"
	$Pausa/Caja/Seguir.add_sibling(_boton_inventario)
	_boton_inventario.pressed.connect(func() -> void:
		alternar_pausa()
		paneles.abrir_inventario())
	$Pausa/Caja/Repetir.pressed.connect(func() -> void: repetir.emit())
	$Pausa/Caja/Ajustes.pressed.connect(_ver_ajustes)
	$Pausa/Caja/Creditos.pressed.connect(_ver_creditos)
	$Pausa/Caja/Salir.pressed.connect(func() -> void: salir.emit())
	$Creditos/Caja/Volver.pressed.connect(_cerrar_creditos)
	$Final/Caja/Otra.pressed.connect(func() -> void: repetir.emit())
	Juego.aviso.connect(func(texto: String, s: float) -> void:
		mensaje.text = texto
		_aviso_t = s)
	Juego.modo_cambiado.connect(_modo)
	Juego.pelea_empezada.connect(func() -> void: _aviso_t = 0.0) # en la pelea no hay textos: se aprende mirando
	Juego.pelea_terminada.connect(func(victoria: bool) -> void:
		_fin_t = 0.0
		$Final/Caja/Titulo.text = "La bestia cae" if victoria else "Has caído"
		$Final/Caja/Texto.text = "Robleda respira tranquila esta noche." if victoria else "El mundo se queda en silencio. Cuando abras los ojos, no será el mismo." if Juego.en_mundo else "La plaza queda en silencio."
		$Final/Caja/Otra.text = "Abrir los ojos" if Juego.en_mundo else "Otra vez")
	var texto := FileAccess.get_file_as_string("res://CREDITOS.md").replace("# ", "").replace("#", "").replace("**", "").replace("`", "")
	$Creditos/Caja/Rollo/Texto.text = texto + "\n\nLicencia de Godot Engine\n\n" + Engine.get_license_text()
	# La versión y la fecha salen de project.godot; las pone herramientas/entregar.sh en cada entrega.
	$Version.text = "Versión %s · %s (Bogotá)" % [ProjectSettings.get_setting("application/config/version"), ProjectSettings.get_setting("application/config/compilado", "sin fecha")]
	paneles.theme = $Portada.theme
	add_child(paneles)
	add_child(ajustes)
	ajustes.cerrado.connect(_cerrar_ajustes)
	var entrada: Button = $Portada/Caja/Creditos.duplicate(0)
	entrada.name = "Ajustes"
	entrada.text = "Configuración"
	$Portada/Caja/Empezar.add_sibling(entrada)
	entrada.pressed.connect(_ver_ajustes)
	paneles.comenzar.connect(func(n: String, m: int, a: Dictionary) -> void: comenzar.emit(n, m, a))
	_nueva.text = "Nueva partida"
	_nueva.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_nueva.pressed.connect(_pedir_nueva)
	_nueva.theme_type_variation = &"Menu"
	$Portada/Caja.add_child(_nueva)
	$Portada/Caja.move_child(_nueva, $Portada/Caja/Empezar.get_index() + 1)
	_nueva.visible = false
	_velo.color = Color(0.02, 0.01, 0.04)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.modulate.a = 0.0
	add_child(_velo)
	_ayuda.theme = $Portada.theme
	_ayuda.add_theme_font_size_override("font_size", 22)
	_ayuda.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_ayuda.add_theme_constant_override("outline_size", 8)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ayuda.offset_top = -38
	_ayuda.offset_bottom = -6
	_ayuda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ayuda)
	move_child($Version, -1)
	_aguante.color = Color(0.05, 0.03, 0.06, 0.8)
	_aguante.size = Vector2(224, 14)
	_aguante_lleno.position = Vector2(3, 3)
	_aguante.add_child(_aguante_lleno)
	juego.add_child(_aguante)
	juego.add_child(minimapa)
	_hacer_monedas()
	_modo(Juego.modo)


## En la partida normal, la portada ofrece seguir donde se dejó o empezar de nuevo.
func portada_del_mundo() -> void:
	$Portada/Caja/Empezar.text = "Continuar" if Partida.hay() else "Empezar"
	_nueva.visible = Partida.hay()
	$Pausa/Caja/Repetir.visible = false
	$Pausa/Caja/Salir.text = "Guardar y salir"


func _pedir_nueva() -> void:
	if not _seguro:
		_seguro = true
		_nueva.text = "Se borrará la partida. ¿Seguro?"
		return
	paneles.preguntar_quien()


## Funde a negro (1) o vuelve a la imagen (0).
func velo(hasta: float, segundos := 0.35) -> void:
	var t := create_tween()
	t.tween_property(_velo, "modulate:a", hasta, segundos)
	await t.finished


func corazones(quedan: int, maximo: int) -> void:
	var fila := $Juego/Corazones
	while fila.get_child_count() < maximo:
		var t := TextureRect.new()
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.stretch_mode = TextureRect.STRETCH_KEEP
		fila.add_child(t)
	for i in fila.get_child_count():
		fila.get_child(i).texture = _lleno if i < quedan else _vacio


## Las monedas que lleva, arriba a la derecha. Salen con la primera.
func _hacer_monedas() -> void:
	_monedas.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_monedas.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_monedas.offset_right = -34
	_monedas.offset_top = 24
	_monedas.add_theme_constant_override("separation", 10)
	var t := TextureRect.new()
	t.texture = load("res://arte/objetos/moneda.png")
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_monedas.add_child(t)
	_cuantas.add_theme_font_size_override("font_size", 34)
	_monedas.add_child(_cuantas)
	juego.add_child(_monedas)


func _ver_monedas() -> void:
	var n := int(Partida.materiales.moneda)
	_monedas.visible = Juego.en_mundo and (n > 0 or not Inventario.es_nuevo("moneda"))
	_cuantas.text = str(n)
	_monedas.position.y = 24.0 + (Minimapa.LADO + 34.0 if minimapa.visible else 0.0) # debajo del minimapa


## El aguante sale bajo los corazones solo mientras no está entero. En rojo, agotado: no se puede cubrir.
func _ver_aguante() -> void:
	var h := Juego.heroe
	_aguante.visible = is_instance_valid(h) and h.vivo and h.guardia < 0.995
	if _aguante.visible:
		var fila: Control = $Juego/Corazones
		_aguante.position = fila.position + Vector2(4, fila.size.y + 10)
		_aguante_lleno.size = Vector2(218 * h.guardia, 8)
		_aguante_lleno.color = Color(0.85, 0.22, 0.18) if h.agotado else Color(0.55, 0.85, 0.45)


## En la pantalla de haber caído, lo que se ha perdido. El texto de siempre ya está puesto.
func contar_perdida(perdido: Dictionary) -> void:
	$Final/Caja/Texto.text += "\n\nHas perdido lo que llevabas en la bolsa: %s." % Recursos.lista(perdido)


func herida() -> void:
	$Juego/Dano.modulate.a = 1.0


func _modo(m: Juego.Modo) -> void:
	portada.visible = m == Juego.Modo.PORTADA
	juego.visible = m != Juego.Modo.PORTADA
	pausa.visible = m == Juego.Modo.PAUSA
	if m != Juego.Modo.FIN:
		final.visible = false
	if m == Juego.Modo.PORTADA:
		$Portada/Caja/Empezar.grab_focus()
	elif m == Juego.Modo.PAUSA:
		$Pausa/Caja/Seguir.grab_focus()


func _process(delta: float) -> void:
	var real := delta / maxf(0.001, Engine.time_scale)
	$Juego/Dano.modulate.a = maxf(0.0, $Juego/Dano.modulate.a - real * 2.2)
	if Juego.modo == Juego.Modo.FIN and not final.visible:
		_fin_t += real
		if _fin_t > 2.2:
			final.visible = true
			$Final/Caja/Otra.grab_focus()
	if Juego.modo == Juego.Modo.JUGANDO:
		_aviso_t -= real
	_ver_aguante()
	_ver_monedas()
	mensaje.visible = _aviso_t > 0.0 and Juego.modo == Juego.Modo.JUGANDO
	_hablar_cerca()
	_ayuda.visible = _menu() != null
	if _ayuda.visible:
		_ayuda.text = "%s · Aceptar" % Controles.aceptar() + ("" if _menu() in [portada, final] else "     %s · Volver" % Controles.volver())
		if paneles.en_mapa():
			_ayuda.text = MapaDibujado.ayuda()
	if creditos.visible:
		$Creditos/Caja/Rollo.scroll_vertical += int(Input.get_axis("ui_up", "ui_down") * 900.0 * real)


## El menú que hay delante, si hay alguno. Los diálogos llevan su propio aviso.
func _menu() -> Control:
	if paneles.ocupado():
		return null if paneles.en_dialogo() or paneles.en_cuaderno() else paneles
	for m: Control in [ajustes, creditos, pausa, final, portada]:
		if m.visible:
			return m
	return null


## Con el mando hace falta tener un botón elegido: si no hay ninguno, el primero del menú.
func _input(e: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() or not _menu() or not (e is InputEventJoypadButton or e is InputEventJoypadMotion or e is InputEventKey):
		return
	for a: String in ["ui_accept", "ui_up", "ui_down", "ui_left", "ui_right"]:
		if e.is_action_pressed(a):
			for b: Button in _menu().find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and not b.disabled:
					b.grab_focus()
					get_viewport().set_input_as_handled()
					return


## Lo más cercano que se puede usar: un vecino, un cartel, un cofre...
func _hablar_cerca() -> void:
	var mejor: Node3D = null
	var h := Juego.heroe
	if Juego.modo == Juego.Modo.JUGANDO and is_instance_valid(h) and h.vivo and not (Juego.en_pelea() and Juego.criatura.peso_camara >= 1.0):
		var cerca := 99.0
		for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
			if v.se_puede_hablar(h) and v.global_position.distance_to(h.global_position) < cerca:
				cerca = v.global_position.distance_to(h.global_position)
				mejor = v
		for i: Interactivo in get_tree().get_nodes_in_group(&"interactivos"):
			if i.disponible(h) and i.global_position.distance_to(h.global_position) < cerca:
				cerca = i.global_position.distance_to(h.global_position)
				mejor = i
	$Juego/Hablar.visible = mejor != null
	var usa := Input.is_action_just_pressed("hablar") and not Juego.recien_vuelto()
	if mejor is Vecino:
		$Juego/Hablar.text = "%s · Hablar con %s" % [Controles.nombre(&"hablar"), mejor.nombre]
		if usa:
			mejor.hablar()
	elif mejor:
		$Juego/Hablar.text = "%s · %s" % [Controles.nombre(&"hablar"), mejor.accion]
		if usa:
			mejor.usar()


func _unhandled_input(e: InputEvent) -> void:
	if Juego.modo == Juego.Modo.JUGANDO and Juego.en_mundo and Juego.heroe.vivo and not Juego.en_pelea():
		if e.is_action_pressed("mapa"):
			paneles.abrir_mapa()
		elif e.is_action_pressed("cuaderno"):
			paneles.abrir_cuaderno()
		elif e.is_action_pressed("inventario"):
			paneles.abrir_inventario()
		elif e.is_action_pressed("pluma"):
			paneles.clavar_pluma()
	if e.is_action_pressed("pausa") or (e.is_action_pressed("ui_cancel") and (creditos.visible or pausa.visible)):
		if creditos.visible:
			_cerrar_creditos()
		else:
			alternar_pausa()


func alternar_pausa() -> void:
	_boton_inventario.visible = Juego.en_mundo and not Juego.en_pelea()
	if Juego.modo == Juego.Modo.JUGANDO:
		get_tree().paused = true
		Juego.modo = Juego.Modo.PAUSA
	elif Juego.modo == Juego.Modo.PAUSA:
		get_tree().paused = false
		Juego.modo = Juego.Modo.JUGANDO


func _ver_creditos() -> void:
	creditos.visible = true
	portada.visible = false
	$Creditos/Caja/Volver.grab_focus()


func _cerrar_creditos() -> void:
	creditos.visible = false
	portada.visible = Juego.modo == Juego.Modo.PORTADA
	(($Portada/Caja/Creditos if portada.visible else $Pausa/Caja/Creditos) as Button).grab_focus()


func _ver_ajustes() -> void:
	portada.visible = false
	pausa.visible = false
	ajustes.abrir()


func _cerrar_ajustes() -> void:
	portada.visible = Juego.modo == Juego.Modo.PORTADA
	pausa.visible = Juego.modo == Juego.Modo.PAUSA
	(($Portada/Caja/Ajustes if portada.visible else $Pausa/Caja/Ajustes) as Button).grab_focus()


var _boton_inventario: Button
