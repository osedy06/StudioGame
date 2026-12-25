class_name Disfrazado
extends Bicho
## El monstruo enorme del prado. Ruge muchísimo.

func _preparar() -> void:
	nombre = "Monstruo del prado"
	vida_maxima = 99.0
	vida = 99.0
	radio = 0.9
	alto_brazos = 3.0
	encarnar("disfraz")
	if Partida.bandera("disfrazado_visto_%d" % Partida.vida):
		queue_free()


func despierta() -> bool:
	return false


func recibir_espada(_dano: float, _desde: Vector3) -> StringName:
	if estado in [&"descubierto", &"huye"]:
		return &"nada"
	_blanco = 0.14
	encarnar("disfraz", 0.6)
	Efectos.polvo(global_position, 24, 1.2, 0.8, 1.2, Color(0.6, 0.5, 0.35))
	Partida.marcar("disfrazado_visto_%d" % Partida.vida)
	Sonido.en("prado_chilla", global_position)
	ir(&"descubierto")
	return &"golpe"


func herir(dano: float, desde: Vector3) -> void:
	recibir_espada(dano, desde)


func _gesto() -> String:
	return "reposo" if estado == &"quieto" else String(estado)


func _piensa(delta: float, d: float) -> void:
	match estado:
		&"quieto":
			_ancho.y = 1.0 + sin(_reloj * 2.0) * 0.02
			mirar(hacia_heroe())
			if d < 5.5:
				Sonido.en("prado_ruge", global_position, 1.1)
				Juego.sacudir(0.45)
				ir(&"ruge")
		&"ruge": # ruge... y retrocede
			_corre.x = sin(t * 85.0) * 0.05
			_ancho = Vector2(1.0 + sin(t * 20.0) * 0.04, 1.05)
			if d < 2.6:
				andar(-hacia_heroe(), 1.2, delta)
				mirar(hacia_heroe())
			if t > 3.2 and d < 5.0:
				Sonido.en("prado_ruge", global_position, 0.9)
				Juego.sacudir(0.3)
				t = 0.0
			if d > 9.0:
				ir(&"quieto")
		&"descubierto":
			_corre.x = sin(t * 60.0) * 0.05
			if t > 0.7:
				Juego.conversar(nombre, ["¡¿Iiiik?! ¡No me hagas daño! ¡El disfraz es para que nadie me moleste!",
					"Vale, vale, te cuento algo a cambio. La bestia ciega del claro...", Mundo.actual.pista_campana.disfrazado],
					load("res://arte/criaturas/disfrazado_descubierto.png"))
				ir(&"huye")
		&"huye":
			var v := -hacia_heroe()
			if not andar(v, 5.6, delta):
				andar(v.rotated(Vector3.UP, 1.2), 5.6, delta)
			aire = absf(sin(t * 12.0)) * 0.3
			if t > 2.6:
				queue_free()
