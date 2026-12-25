class_name Viajero
extends Visita
## Alguien de paso por Robleda. Entra por la puerta del bosque, va a su sitio y allí se queda hasta que le toca irse.
## Cuándo viene y cuánto se queda lo lleva viajeros.gd; lo que dice y lo que ofrece, papeles.gd.

var quien := ""
var se_marcha := false


## "por" es el camino entero, y el último punto, su sitio. Si no viene andando, ya está allí.
static func nuevo(id: String, por: Array[Vector2], andando: bool) -> Viajero:
	var v := Viajero.new()
	v.quien = id
	v.modelo = id
	v.nombre = GENTE[id][0]
	v.alto = GENTE[id][1]
	var desde: Vector2 = por[0] if andando else por[-1]
	Juego.zona.anadir(v, desde.x, desde.y)
	v._casa = Juego.zona.punto(por[-1].x, por[-1].y)
	if andando:
		v.ir(por.slice(1))
	v.al_hablar = func() -> void: Papeles.hablar(id, v)
	return v


func marchar(por: Array[Vector2]) -> void:
	se_marcha = true
	al_hablar = Callable()
	paseo = 0.0
	ir(por, queue_free)


func _process(delta: float) -> void:
	if _huye and not valiente and not ruta.is_empty():
		ruta.clear()
	super(delta)
	_calla -= delta
	if _calla <= 0.0 and not _huye and visible and ruta.is_empty() and al_hablar.is_valid() and Juego.modo == Juego.Modo.JUGANDO \
			and is_instance_valid(Juego.heroe) and Juego.heroe.global_position.distance_to(global_position) < 4.2:
		_calla = 75.0
		dice(Guardia._una(Papeles.AL_PASAR[quien]))
		if _figura:
			_figura.saludar()


func hablar() -> void:
	_calla = 75.0
	super()


## Tras un ataque, otra vez en su sitio.
func reponer() -> void:
	if se_marcha:
		queue_free()
		return
	_huye = false
	visible = true
	if ruta.is_empty():
		position = _casa
