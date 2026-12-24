extends CanvasLayer
## Todo lo que se ve por encima del juego: portada, corazones, mensajes, pausa, créditos y final.

signal empezar
signal repetir
signal salir
signal comenzar(nombre: String, motivo: int)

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
var _nueva := Button.new()
var _velo := ColorRect.new()
var _seguro := false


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
	$Pausa/Caja/Paseo.pressed.connect(_alternar_paseo)
	$Pausa/Caja/Calidad.pressed.connect(_cambiar_calidad)
	$Pausa/Caja/Pantalla.pressed.connect(_cambiar_pantalla)
	_boton_ambiente = $Pausa/Caja/Calidad.duplicate(0)
	_boton_ambiente.name = "Ambiente"
	$Pausa/Caja/Calidad.add_sibling(_boton_ambiente)
	_boton_ambiente.pressed.connect(func() -> void:
		Sonido.ambiente = (Sonido.ambiente + 2) % 3
		_etiqueta_ambiente())
	_boton_musica = _boton_ambiente.duplicate(0)
	_boton_musica.name = "Musica"
	_boton_ambiente.add_sibling(_boton_musica)
	_boton_musica.pressed.connect(func() -> void:
		Sonido.musica = (Sonido.musica + 2) % 3
		_etiqueta_ambiente())
	_etiqueta_ambiente()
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
	_etiqueta_calidad()
	paneles.theme = $Portada.theme
	add_child(paneles)
	paneles.comenzar.connect(func(n: String, m: int) -> void: comenzar.emit(n, m))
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
	move_child($Version, -1)
	_modo(Juego.modo)


## En la partida normal, la portada ofrece seguir donde se dejó o empezar de nuevo.
func portada_del_mundo() -> void:
	$Portada/Caja/Empezar.text = "Continuar" if Partida.hay() else "Empezar"
	_nueva.visible = Partida.hay()
	$Pausa/Caja/Repetir.visible = false
	_poner_controles()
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
	mensaje.visible = _aviso_t > 0.0 and Juego.modo == Juego.Modo.JUGANDO
	_hablar_cerca()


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
	if mejor is Vecino:
		$Juego/Hablar.text = "F · Hablar con %s" % mejor.nombre
		if Input.is_action_just_pressed("hablar"):
			mejor.hablar()
	elif mejor:
		$Juego/Hablar.text = "F · %s" % mejor.accion
		if Input.is_action_just_pressed("hablar"):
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
	if e.is_action_pressed("pausa"):
		if creditos.visible:
			_cerrar_creditos()
		else:
			alternar_pausa()


## Solo se nombra lo que ya se sabe hacer.
func _poner_controles() -> void:
	var t := "WASD o flechas: moverte · Shift: correr · Ctrl: sigilo · Espacio: saltar · Clic o J: espada\n"
	if Partida.sabe(&"bloquear"):
		t += "Clic derecho o L (mantener): bloquear   "
	if Partida.sabe(&"dash"):
		t += "Doble toque de dirección o K: dash"
	if Farol.lo_tiene():
		t += "   R: farol"
	if not t.ends_with("\n"):
		t += "\n"
	$Pausa/Caja/Controles.text = t + "F: hablar, leer, abrir%s \nI o Tab: inventario · M: mapa · C: cuaderno · V: clavar una pluma\nQ y E: girar la vista · Esc: pausa" % (", talar y picar (mantener)" if Recursos.nivel("hacha") + Recursos.nivel("pico") > 0 else "")


func alternar_pausa() -> void:
	_boton_inventario.visible = Juego.en_mundo and not Juego.en_pelea()
	if Juego.en_mundo:
		_poner_controles()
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


func _alternar_paseo() -> void:
	Juego.paseo = not Juego.paseo
	$Pausa/Caja/Paseo.text = "Modo paseo: %s" % ("sí" if Juego.paseo else "no")


func _cambiar_calidad() -> void:
	Calidad.siguiente()
	_etiqueta_calidad()


func _etiqueta_calidad() -> void:
	$Pausa/Caja/Calidad.text = "Efectos de luz: %s" % ["bajos", "medios", "altos"][Calidad.nivel]


var _boton_ambiente: Button
var _boton_musica: Button
var _boton_inventario: Button


func _etiqueta_ambiente() -> void:
	_boton_ambiente.text = "Sonido de ambiente: %s" % ["no", "bajo", "normal"][Sonido.ambiente]
	_boton_musica.text = "Música: %s" % ["no", "baja", "normal"][Sonido.musica]


func _cambiar_pantalla() -> void:
	var completa := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if completa else DisplayServer.WINDOW_MODE_FULLSCREEN)
