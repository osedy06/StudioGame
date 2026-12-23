extends CanvasLayer
## Todo lo que se ve por encima del juego: portada, corazones, mensajes, pausa, créditos y final.

signal empezar
signal repetir

const CONSEJOS := [
	"WASD o flechas: moverte · Espacio o clic: espada · Shift o K: esquivar · F: hablar",
	"Pegarle de frente no sirve: se cubre o salta. Haz que falle y castígala.",
	"Ponte delante de un muro o de un pilar cuando vaya a embestir.",
	"Dale un espadazo a un barril: sale volando y le rompe la guardia.",
	"Q y E: girar la vista · Esc: pausa",
]

var _aviso_t := 0.0
var _consejo := -1
var _consejo_t := 0.0
var _lleno: Texture2D = preload("res://arte/interfaz/corazon.png")
var _vacio: Texture2D = preload("res://arte/interfaz/corazon_vacio.png")
var _fin_t := 0.0

@onready var portada: Control = $Portada
@onready var juego: Control = $Juego
@onready var pausa: Control = $Pausa
@onready var creditos: Control = $Creditos
@onready var final: Control = $Final
@onready var mensaje: Label = $Juego/Mensaje


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	$Portada/Caja/Empezar.pressed.connect(func() -> void: empezar.emit())
	$Portada/Caja/Creditos.pressed.connect(_ver_creditos)
	$Pausa/Caja/Seguir.pressed.connect(alternar_pausa)
	$Pausa/Caja/Repetir.pressed.connect(func() -> void: repetir.emit())
	$Pausa/Caja/Paseo.pressed.connect(_alternar_paseo)
	$Pausa/Caja/Calidad.pressed.connect(_cambiar_calidad)
	$Pausa/Caja/Pantalla.pressed.connect(_cambiar_pantalla)
	$Pausa/Caja/Creditos.pressed.connect(_ver_creditos)
	$Pausa/Caja/Salir.pressed.connect(func() -> void: get_tree().quit())
	$Creditos/Caja/Volver.pressed.connect(_cerrar_creditos)
	$Final/Caja/Otra.pressed.connect(func() -> void: repetir.emit())
	Juego.aviso.connect(func(texto: String, s: float) -> void:
		mensaje.text = texto
		_aviso_t = s)
	Juego.modo_cambiado.connect(_modo)
	Juego.pelea_empezada.connect(func() -> void:
		_consejo = 0
		_consejo_t = 1.5)
	Juego.pelea_terminada.connect(func(victoria: bool) -> void:
		_fin_t = 0.0
		$Final/Caja/Titulo.text = "La bestia cae" if victoria else "Has caído"
		$Final/Caja/Texto.text = "Robleda respira tranquila esta noche." if victoria else "Mira cómo se prepara antes de atacar: siempre avisa.")
	var texto := FileAccess.get_file_as_string("res://CREDITOS.md").replace("# ", "").replace("#", "").replace("**", "").replace("`", "")
	$Creditos/Caja/Rollo/Texto.text = texto + "\n\nLicencia de Godot Engine\n\n" + Engine.get_license_text()
	_etiqueta_calidad()
	_modo(Juego.modo)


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
		if _consejo >= 0 and _consejo < CONSEJOS.size():
			_consejo_t -= real
			if _consejo_t <= 0.0:
				Juego.decir(CONSEJOS[_consejo], 6.0)
				_consejo += 1
				_consejo_t = 8.0
	mensaje.visible = _aviso_t > 0.0 and Juego.modo == Juego.Modo.JUGANDO
	_hablar_cerca()


func _hablar_cerca() -> void:
	var cerca: Vecino = null
	if Juego.modo == Juego.Modo.JUGANDO and Juego.heroe:
		for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
			if v.se_puede_hablar(Juego.heroe):
				cerca = v
	$Juego/Hablar.visible = cerca != null
	if cerca:
		$Juego/Hablar.text = "F · Hablar con %s" % cerca.nombre
		if Input.is_action_just_pressed("hablar"):
			cerca.hablar()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa"):
		if creditos.visible:
			_cerrar_creditos()
		else:
			alternar_pausa()


func alternar_pausa() -> void:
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


func _cambiar_pantalla() -> void:
	var completa := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if completa else DisplayServer.WINDOW_MODE_FULLSCREEN)
