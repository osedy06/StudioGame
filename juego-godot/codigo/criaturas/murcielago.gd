class_name Murcielago
extends Bicho
## Da vueltas fuera de tu alcance. Se queda quieto y sube justo antes de tirarse; tras el picado queda aturdido en el suelo.

var _pica := Vector3.ZERO
var _calma := 0.0
var _fase := 0.0
var _remonta := false
var _otra := false                 ## remonta y se vuelve a tirar en lugar de caer aturdido


func _preparar() -> void:
	nombre = "Murciélago"
	voz = "murci"
	vida_maxima = 1.6
	vida = vida_maxima
	radio = 0.5
	alto_brazos = 2.6
	encarnar("murcielago", 1.1)
	aire = 2.0
	_fase = Juego.uno_de(0, TAU)


func _gesto() -> String:
	return String(estado) if estado in [&"apunta", &"pica", &"aturdido"] else "reposo"


func despierta() -> bool:
	return viva() and estado != &"quieto" and lejos() < 9.0


func calmarse() -> void:
	ir(&"quieto")


func guardia(_desde: Vector3) -> StringName:
	return &"golpe" if aire < 1.15 else &"nada"


func _volar(meta: Vector3, rapidez: float, delta: float) -> void:
	var v := (meta - global_position) * Vector3(1, 0, 1)
	if v.length() > 0.1:
		andar(v.normalized(), rapidez, delta)


func _piensa(delta: float, d: float) -> void:
	_calma -= delta
	_ancho.y = 0.66 if int(_reloj * (26.0 if estado == &"apunta" else 12.0)) % 2 else 1.06
	match estado:
		&"quieto":
			_volar(casa + Vector3(sin(_reloj + _fase), 0, cos(_reloj * 1.3 + _fase)) * 2.0, 2.4, delta)
			aire = lerpf(aire, 2.0, 1.0 - exp(-3.0 * delta))
			if d < nota(7.0):
				suena("ronda")
				ir(&"ronda")
		&"ronda":
			var h := Juego.heroe.global_position
			_volar(h + Vector3(sin(_reloj * 2.2 + _fase) * 2.4, 0, cos(_reloj * 2.9 + _fase) * 1.6), 3.8, delta)
			aire = lerpf(aire, 1.9, 1.0 - exp(-4.0 * delta))
			if _calma <= 0.0 and d < 4.5 and t > 0.8:
				suena("chilla")
				_otra = nivel > 0 and Juego.azar.randf() < 0.2 + 0.1 * nivel
				ir(&"apunta")
			elif d > 11.0:
				ir(&"quieto")
		&"apunta":
			aire = lerpf(aire, 2.6, 1.0 - exp(-6.0 * delta))
			mirar(hacia_heroe())
			if t > 0.45:
				if not _remonta and Juego.azar.randf() < 0.25: # se lo piensa mejor
					_calma = 0.5
					ir(&"ronda")
					return
				_remonta = false
				_pica = hacia_heroe()
				suena("pica")
				ir(&"pica")
		&"pica":
			mover(_pica * 9.0 * delta)
			aire = maxf(0.15, aire - 5.5 * delta)
			_ladeo = mira * 0.5
			estela(delta)
			if aire < 1.5:
				tocar_heroe(0.8)
			if t > 0.5:
				if _otra:
					_otra = false
					_remonta = true
					suena("chilla", 1.2)
					ir(&"apunta")
					return
				salto_polvo()
				ir(&"aturdido")
		&"aturdido":
			aire = 0.12 + absf(sin(t * 9.0)) * 0.1
			_ancho.y = 0.8
			_ladeo = sin(t * 8.0) * 0.35
			if t > 1.2:
				_calma = Juego.uno_de(0.8, 2.0)
				ir(&"ronda")


func soltar() -> void:
	if Juego.azar.randf() < 0.5:
		botin("esencia")
