class_name Mimico
extends Bicho
## Parece un cofre. Respira. Salta a morder, y cuando cae mal se queda con la tapa abierta.

var _hacia := Vector3.ZERO
var _saltos := 0


func _preparar() -> void:
	nombre = "Cofre"
	voz = "mimico"
	vida_maxima = 8.0
	pega = 2
	vida = vida_maxima
	radio = 0.6
	vestir("objetos/cofre", 1.0)


func dura() -> bool:
	return true


func guardia(_desde: Vector3) -> StringName:
	if estado == &"quieto":
		_despertar()
		return &"golpe"
	return &"bloqueo" if estado == &"cerrado" else super(_desde)


func _despertar() -> void:
	suena("abre")
	Juego.sacudir(0.15)
	_saltos = 0
	ir(&"cerrado")


func calmarse() -> void:
	ir(&"vuelve")


func _piensa(delta: float, d: float) -> void:
	match estado:
		&"quieto":
			_ancho.y = 1.0 + maxf(0.0, sin(_reloj * 1.3)) * 0.035
			if d < 1.35:
				_despertar()
		&"vuelve":
			volver(3.0, delta)
		&"cerrado":
			_ancho = Vector2(1.12, 0.8)
			_corre.x = sin(t * 80.0) * 0.05
			if t > (0.32 if _saltos % 3 == 1 else 0.6): # el segundo salto llega antes
				_hacia = hacia_heroe() if _saltos % 3 != 2 else hacia_heroe().rotated(Vector3.UP, Juego.uno_de(-1.2, 1.2))
				suena("muerde")
				ir(&"salta")
		&"salta":
			var k := t / 0.42
			aire = sin(minf(1.0, k) * PI) * 1.1
			_ladeo = mira * 0.5 * k
			mover(_hacia * 6.5 * delta)
			mirar(_hacia)
			if aire < 0.7:
				tocar_heroe(1.0)
			if k >= 1.0:
				aire = 0.0
				salto_polvo()
				_saltos += 1
				ir(&"boca" if _saltos % 3 == 0 else &"cerrado")
		&"boca":
			_ancho = Vector2(0.92, 1.2 + sin(t * 16.0) * 0.06)
			if t > 1.5:
				ir(&"cerrado")


func rechazada() -> void:
	super()
	aire = 0.0
	_saltos = 0
	ir(&"boca")


func soltar() -> void:
	for i in 2:
		botin("esencia")
	botin("cristal")
