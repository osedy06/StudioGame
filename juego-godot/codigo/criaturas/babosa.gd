class_name Babosa
extends Bicho
## Salta hacia ti. Las grandes, al caer, se parten en dos. Alguna se aplasta hasta parecer un charco y espera.

var grande := false
var charco := false
var _espera := 1.0
var _hacia := Vector3.ZERO
var _plomo := false                ## salto cargado: tiembla antes, y al caer salpica alrededor


func _preparar() -> void:
	nombre = "Babosa"
	voz = "babosa"
	vida_maxima = 4.0 if grande else 2.0
	vida = vida_maxima
	radio = 0.65 if grande else 0.45
	encarnar("babosa", 1.25 if grande else 0.8)
	_blando = true
	_espera = Juego.uno_de(0.4, 1.6)


func calmarse() -> void:
	ir(&"quieto")


func guardia(_desde: Vector3) -> StringName:
	if charco and estado == &"quieto": # un charco: la espada pasa por encima, pero la despierta
		_brinca(-hacia_heroe(), 0.3)
		return &"nada"
	return &"golpe" if aire < 0.55 else &"nada"


func leido() -> StringName:
	_brinca(-hacia_heroe(), 0.05)
	return &"golpe"


func _brinca(dir: Vector3, espera: float) -> void:
	_hacia = dir
	_espera = espera
	_plomo = grande and nivel >= 2 and despierta() and Juego.azar.randf() < 0.35
	if _plomo:
		_espera += 0.4
	ir(&"encoge")


func _piensa(delta: float, d: float) -> void:
	var r := sin(_reloj * 2.6 + casa.x) * 0.05
	match estado:
		&"quieto":
			_ancho = Vector2(1.45, 0.16 + r * 0.3) if charco else Vector2(1.0 - r, 1.0 + r)
			_espera -= delta
			if d < (1.7 if charco else 6.5):
				_brinca(hacia_heroe(), 0.22)
			elif not charco and _espera <= 0.0:
				_espera = Juego.uno_de(1.5, 3.5)
				_hacia = Vector3(Juego.uno_de(-1, 1), 0, Juego.uno_de(-1, 1)).normalized()
				if (global_position - casa).length() > 3.0:
					_hacia = (casa - global_position).normalized()
				_brinca(_hacia, 0.25)
		&"encoge":
			var k := clampf(t / maxf(0.05, _espera), 0, 1)
			_ancho = Vector2(1 + 0.3 * k, 1 - (0.5 if _plomo else 0.34) * k)
			if _plomo:
				_corre.x = sin(t * 80.0) * 0.05 * k
			if t > _espera:
				suena("salta", 1.0 if grande else 0.7)
				mirar(_hacia)
				ir(&"salta")
		&"salta":
			var k := t / 0.42
			mover(_hacia * (5.2 if grande else 4.6) * delta, true)
			aire = sin(minf(1.0, k) * PI) * (1.6 if _plomo else 1.0 if grande else 0.7)
			_ancho = Vector2(0.8, 1.25) if k < 0.5 else Vector2(0.94, 1.08)
			if aire < 0.5:
				tocar_heroe(radio + 0.35)
			if k >= 1.0:
				aire = 0.0
				salto_polvo()
				if _plomo:
					_plomo = false
					Efectos.polvo(global_position, 22, 1.8, 0.7, 0.9, Color(0.5, 0.75, 0.4))
					Juego.sacudir(0.25)
					tocar_heroe(2.1)
				suena("cae", 1.0 if grande else 0.6)
				_espera = Juego.uno_de(0.45, 1.3)
				ir(&"descansa")
		&"descansa":
			_ancho = Vector2(1.0 - r, 1.0 + r)
			if t > _espera:
				if d > 9.0:
					ir(&"quieto")
				else: # a veces salta de lado y no hacia ti
					var dir := hacia_heroe()
					if Juego.azar.randf() < 0.3:
						dir = dir.rotated(Vector3.UP, 1.2 * (1.0 if Juego.azar.randf() < 0.5 else -1.0))
					_brinca(dir, Juego.uno_de(0.18, 0.4))


func despierta() -> bool:
	return viva() and estado != &"quieto" and lejos() < 9.0


func morir() -> void:
	super()
	if not grande:
		return
	for lado: float in [-1.0, 1.0]:
		var b := Babosa.new()
		b.position = position + hacia_heroe().rotated(Vector3.UP, PI / 2 * lado) * 0.6
		get_parent().add_child.call_deferred(b)
		b._empujar_al_nacer.call_deferred(hacia_heroe().rotated(Vector3.UP, 2.2 * lado))


func _empujar_al_nacer(dir: Vector3) -> void:
	_brinca(dir, 0.02)


func soltar() -> void:
	if not grande and Juego.azar.randf() < 0.55:
		botin("esencia")
