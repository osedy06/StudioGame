class_name Esqueleto
extends Bicho
## Escudo siempre por delante, y se gira despacio. Encadena tajos avanzando y solo al acabar jadea, sin guardia.
## Cubrirse no lo cansa: pararle un tajo justo a tiempo, sí. Si la espada choca mucho con su escudo, contesta con él.

const TAJOS := 2                   ## los que encadena antes de cansarse
const JADEO := 1.0                ## segundos sin guardia al cansarse
const JADEO_MAESTRO := 0.85
const JADEO_PARADO := 1.25        ## si le pararon el tajo justo a tiempo
const EMBESTIDA := 1.2            ## lo que avanza al contestar con el escudo
const PASO := 2.6                 ## lo rápido que avanza entre tajo y tajo

var rumbo := 0.0
var maestro := false               ## el de la torre: más duro, enseña algo a quien lo observa
var _choques := 0
var _amago := false
var _van := 0                      ## tajos que lleva seguidos
var _tope := TAJOS                 ## los que dará esta vez; con jefes vencidos, a veces uno más
var _descanso := JADEO


func _preparar() -> void:
	nombre = "Esqueleto"
	voz = "esqueleto"
	vida_maxima = 13.0 if maestro else 8.0
	pega = 2 if maestro else 1
	vida = vida_maxima
	radio = 0.55
	encarnar("esqueleto", 1.17 if maestro else 1.0)


func _gesto() -> String:
	match estado:
		&"anda", &"vuelve": return "andar"
		&"aviso", &"tajo", &"empuja", &"jadea": return String(estado)
	return "reposo"


func dura() -> bool:
	return true


func _con_guardia() -> bool:
	return estado in [&"quieto", &"anda", &"aviso", &"empuja", &"vuelve"]


func guardia(desde: Vector3) -> StringName:
	var d := desde - global_position
	if _con_guardia() and absf(angle_difference(rumbo, atan2(d.x, d.z))) < 1.25:
		_choques += 1
		if _choques >= 2 and estado == &"anda":
			_choques = 0
			_devolver()
		return &"bloqueo"
	return &"golpe"


func leido() -> StringName:
	var d := hacia_heroe()
	rumbo = atan2(d.x, d.z)
	_devolver()
	return &"bloqueo"


## Contesta con el escudo y sigue con la espada.
func _devolver() -> void:
	_van = 0
	_tope = TAJOS
	ir(&"empuja")


func _piensa(delta: float, d: float) -> void:
	var quiere := atan2(hacia_heroe().x, hacia_heroe().z)
	match estado:
		&"quieto":
			_ancho.y = 1.0 + sin(_reloj * 2.0) * 0.015
			if d < nota(6.5):
				rumbo = quiere
				suena("despierta")
				ir(&"anda")
		&"vuelve":
			volver(1.6, delta)
		&"anda":
			rumbo = rotate_toward(rumbo, quiere, 2.3 * delta)
			var f := Vector3(sin(rumbo), 0, cos(rumbo))
			if d > 1.9:
				andar(f, 1.9, delta)
				_ladeo = sin(paso_a * 7.0) * 0.05
			elif _otro_ataca(): # espera su turno, rodeando
				andar(f.rotated(Vector3.UP, 1.5), 1.3, delta)
			elif t > 0.35:
				_amago = Juego.azar.randf() < 0.3
				_van = 0
				_tope = TAJOS + int(nivel > 0 and Juego.azar.randf() < 0.2 + 0.12 * nivel)
				suena("alza")
				ir(&"aviso")
		&"aviso":
			var k := minf(1.0, t / 0.6)
			_corre.x = -mira * 0.2 * k + (sin(t * 80.0) * 0.03 if k > 0.7 else 0.0)
			_ladeo = -mira * 0.16 * k
			if _van > 0: # entre tajo y tajo no se queda quieto: recular no basta
				rumbo = rotate_toward(rumbo, quiere, 2.3 * delta)
				if d > 1.4:
					mover(Vector3(sin(rumbo), 0, cos(rumbo)) * PASO * delta)
			if t > (0.42 if _amago else 0.62):
				if _amago: # hace el gesto, no corta, y corta cuando ya te has movido
					_amago = false
					t = 0.12
					return
				_tajo(quiere)
		&"empuja":
			var k := minf(1.0, t / 0.38)
			_ancho = Vector2(1 + 0.1 * k, 1 - 0.1 * k)
			_corre.x = -mira * 0.15 * k
			if t > 0.38:
				if d > 1.2: # el rebote aparta al héroe: sin avanzar primero, el tajo no llega
					mover(Vector3(sin(rumbo), 0, cos(rumbo)) * minf(EMBESTIDA, d - 1.2))
				_tajo(rumbo)
		&"tajo":
			var k := maxf(0.0, 1.0 - t / 0.3)
			_corre.x = mira * 0.35 * k
			_ladeo = mira * 0.22 * k
			if t > 0.3:
				if _van < _tope:
					suena("alza", 1.2)
					ir(&"aviso")
					t = 0.2
				else:
					_cansarse(JADEO_MAESTRO if maestro else JADEO)
		&"jadea":
			_ancho.y = 0.92 + sin(t * 14.0) * 0.04
			_ladeo = mira * 0.14
			if t > _descanso:
				rumbo = quiere
				_choques = 0
				ir(&"anda")
	if _con_guardia():
		mirar(Vector3(sin(rumbo), 0, cos(rumbo)))


func _cansarse(segundos: float) -> void:
	_descanso = segundos
	_van = _tope
	ir(&"jadea")


func _tajo(quiere: float) -> void:
	_van += 1
	rumbo = rotate_toward(rumbo, quiere, 0.7)
	mirar(Vector3(sin(rumbo), 0, cos(rumbo)))
	suena("tajo", 1.2)
	Efectos.tajo(global_position + Vector3.UP * 0.9, rumbo, {"radio": 1.9, "ancho": 0.6, "colores": [Vector3(1, 1.1, 1.3), Vector3(0.4, 0.5, 0.8), Vector3(0.1, 0.1, 0.3)]})
	ir(&"tajo")
	var d := hacia_heroe()
	if absf(angle_difference(rumbo, atan2(d.x, d.z))) < 1.2:
		tocar_heroe(2.1)


func _otro_ataca() -> bool:
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		if c != self and c is Esqueleto and c.estado in [&"aviso", &"tajo", &"empuja"] and c.global_position.distance_to(global_position) < 7.0:
			return true
	return false


func rechazada() -> void:
	super()
	if Juego.heroe.contra > 0.0: # solo lo descoloca que se lo paren justo a tiempo
		_cansarse(JADEO_PARADO)


func soltar() -> void:
	botin("hierro" if Juego.azar.randf() < 0.5 else "esencia")
