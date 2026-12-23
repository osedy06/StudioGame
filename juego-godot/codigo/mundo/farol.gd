class_name Farol
extends Node3D
## El farol del espejo: su luz fría acompaña al héroe y descubre lo que no es verdad.
## Lo pone principal.gd una sola vez. Se enciende y se apaga con la acción "farol".

const ALCANCE := 9.0

static var fuerza := 0.0             ## 0 apagado, 1 encendido (sube y baja poco a poco)
static var _donde := Vector3.ZERO
var _luz := OmniLight3D.new()
var _dibujo := Figura.new()
var _t := 0.0


## Cuánto alumbra el farol en un punto, de 0 a 1.
static func alumbra(p: Vector3) -> float:
	return fuerza * clampf((ALCANCE - p.distance_to(_donde)) / 1.5, 0.0, 1.0)


static func lo_tiene() -> bool:
	return Partida.bandera("farol")


static func encendido() -> bool:
	return lo_tiene() and Partida.bandera("farol_encendido")


func _ready() -> void:
	fuerza = 0.0
	if not InputMap.has_action(&"farol"):
		InputMap.add_action(&"farol")
		var t := InputEventKey.new()
		t.physical_keycode = KEY_R
		InputMap.action_add_event(&"farol", t)
		var j := InputEventJoypadButton.new()
		j.button_index = JOY_BUTTON_LEFT_STICK
		InputMap.action_add_event(&"farol", j)
	_luz.light_color = Color(0.72, 0.88, 1.0)
	_luz.light_specular = 0.0
	_luz.omni_range = 12.0
	_luz.position.y = 1.2
	add_child(_luz)
	_dibujo.dibujo = load("res://arte/objetos/farol_mano.png")
	_dibujo.relieve = load("res://arte/objetos/farol_mano_relieve.png")
	_dibujo.alto = 0.55
	_dibujo.brillo = 1.4
	add_child(_dibujo)


func _process(delta: float) -> void:
	_t += delta
	fuerza = move_toward(fuerza, 1.0 if encendido() else 0.0, delta * 4.0)
	visible = fuerza > 0.0 and is_instance_valid(Juego.heroe) and Juego.heroe.visible
	if not visible:
		return
	var h := Juego.heroe
	_donde = h.global_position
	var f := h.adelante()
	var lado := f.cross(Vector3.UP)          # a la izquierda del héroe: la espada va a la derecha
	global_position = h.global_position - lado * 0.5 + f * 0.12 + Vector3.UP * (0.75 + sin(_t * 3.0) * 0.03)
	_dibujo.rotation.z = sin(_t * 2.3) * 0.08
	_luz.light_energy = fuerza * (2.3 + sin(_t * 5.0) * 0.12)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"farol") and lo_tiene() and Juego.modo == Juego.Modo.JUGANDO:
		Partida.marcar("farol_encendido", not encendido())
		Sonido.tocar("esquiva_perfecta" if encendido() else "pagina", 0.6)
