class_name VozDeHueso
extends Interactivo
## Lo que sonaba dentro de la bestia sin ojos. Al cogerlo se aprende a saltar otra vez en el aire. Aviso: es un secreto.

var _f: CuerpoCampana
var _t := 0.0


func _ready() -> void:
	accion = "Recoger"
	_f = CuerpoCampana.nuevo("hueso")
	_f.scale = Vector3.ONE * 0.42
	add_child(_f)
	var l := OmniLight3D.new()
	l.light_color = Color(0.72, 0.85, 1.0)
	l.light_energy = 1.6
	l.omni_range = 4.0
	l.light_specular = 0.0
	l.position.y = 0.9
	add_child(l)


func _process(delta: float) -> void:
	var antes := _t
	_t += delta
	# da dos botes seguidos, el segundo más alto, y se queda quieto un momento
	var u := fmod(_t, 2.6)
	var y := 0.0
	if u < 0.45:
		y = sin(u / 0.9 * PI) * 0.55
	elif u < 1.2:
		y = 0.55 + sin((u - 0.45) / 0.75 * PI) * 0.75 - 0.55 * smoothstep(0.75, 1.2, u)
	_f.position.y = 0.95 + y
	_f.mecer(sin(_t * 9.0) * 0.3)
	if fmod(antes, 2.6) < 0.45 and u >= 0.45:
		Efectos.chispas(_f.global_position, 8, Color(0.75, 0.88, 1.0), 2.0)


func usar() -> void:
	visible = false
	set_process(false)
	Partida.aprender(&"doble")
	var p := Juego.heroe.global_position + Vector3.UP
	Sonido.tocar("cofre")
	Sonido.tocar("campana_hueso", 0.8)
	Efectos.chispas(p, 50, Color(0.75, 0.88, 1.0), 6.0)
	Efectos.destello(p + Vector3.UP * 0.5, Color(0.7, 0.85, 1), 6.0, 0.8)
	Juego.sacudir(0.2)
	Juego.conversar("", ["Es un cascabel de hueso, todavía tibio. No tiene nada dentro, y aun así suena.",
		"Cuando saltas, suena también debajo de ti, como si el aire tuviera un escalón. (Segundo salto: en el aire, pulsa otra vez %s.)" % Controles.texto(&"saltar")], null, Callable(), false)
	queue_free()
