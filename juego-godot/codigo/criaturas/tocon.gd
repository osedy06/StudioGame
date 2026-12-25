class_name Tocon
extends Bicho
## Un tocón entre otros tocones. Este tiene ojos. Con dos golpes se cierra; sale girando y luego se marea.

var _golpes: Array[float] = []
var _hacia := Vector3.ZERO


func _preparar() -> void:
	nombre = "Tocón"
	voz = "tocon"
	vida_maxima = 9.0
	vida = vida_maxima
	radio = 0.6
	vestir("criaturas/tocon", 0.8)


func dura() -> bool:
	return true


func calmarse() -> void:
	ir(&"vuelve")


func despierta() -> bool:
	return super() and estado != &"quieto"


func _abrir_ojos() -> void:
	mirar(hacia_heroe())
	encarnar("tocon")
	suena("despierta")
	Efectos.grava(global_position, 10, 4.0, Color(0.45, 0.3, 0.2))
	ir(&"nace")


func guardia(_desde: Vector3) -> StringName:
	if estado == &"quieto":
		_abrir_ojos()
		return &"golpe"
	return &"bloqueo" if estado in [&"cierra", &"zumba", &"gira"] else &"golpe"


func al_herir() -> void:
	_golpes = _golpes.filter(func(x: float) -> bool: return _reloj - x < 1.5)
	_golpes.append(_reloj)
	if _golpes.size() >= 2 and estado != &"mareado":
		_golpes.clear()
		ir(&"cierra")


func _gesto() -> String:
	return {&"anda": "andar", &"vuelve": "andar", &"zumba": "cierra"}.get(estado, estado)


func _piensa(delta: float, d: float) -> void:
	match estado:
		&"quieto":
			if d < 1.7:
				_abrir_ojos()
		&"vuelve":
			volver(2.0, delta)
			if estado == &"quieto":
				vestir("criaturas/tocon", 0.8)
		&"nace":
			var k := maxf(0.0, 1.0 - t / 0.3)
			_ancho = Vector2(1 - 0.25 * k, 1 + 0.35 * k)
			if t > 0.45:
				ir(&"anda")
		&"anda":
			if d > 1.0:
				andar(hacia_heroe(), 2.3, delta)
				_ladeo = sin(paso_a * 10.0) * 0.12
				aire = absf(sin(paso_a * 10.0)) * 0.08
			tocar_heroe(0.95)
			if t > 2.6 and d < 4.0: # no hace falta que le pegues para que gire
				ir(&"cierra")
		&"cierra":
			aire = 0.0
			_ancho = Vector2(1.18, 0.72)
			if t > 0.55:
				suena("carga")
				ir(&"zumba")
		&"zumba":
			_ancho = Vector2(1.18, 0.72)
			_corre.x = sin(t * 100.0) * 0.06
			if t > 0.5:
				_hacia = hacia_heroe()
				suena("gira")
				ir(&"gira")
		&"gira":
			_ancho = Vector2(cos(t * 34.0) * 1.1, 0.9)
			# corrige el rumbo mientras gira y rebota en las paredes
			_hacia = _hacia.slerp(hacia_heroe(), 1.0 - exp(-1.6 * delta)) if _hacia.dot(hacia_heroe()) > -0.9 else _hacia
			if not mover(_hacia * 6.6 * delta):
				_hacia = _hacia.rotated(Vector3.UP, 2.3)
				suena("dolor", 0.7)
			tocar_heroe(1.25)
			if t > (1.0 if nivel < 2 else 1.7):
				ir(&"mareado")
		&"mareado":
			_ladeo = sin(t * 6.0) * 0.22
			if t > 1.5:
				ir(&"anda")


func rechazada() -> void:
	super()
	ir(&"mareado")


func soltar() -> void:
	botin("esencia")
	if Juego.azar.randf() < 0.4:
		botin("hierro")
