class_name Lobo
extends Bicho
## Dos lobos. Uno ruge mucho y es pura fachada; el otro parece manso y no lo es.
## El dibujo engaña. La sombra, no.

const TAMANO := 1.2

var fanfarron := false
var _orbita := 0.0
var _vuelta := 1.0
var _carga := Vector3.ZERO
var _salto := Vector3.ZERO
var _finge := false
var _piensa_t := 1.2
var _atras := 0.0
var _seguida := 0


func _preparar() -> void:
	nombre = "Lobo"
	voz = "lobo"
	radio = 0.7
	alto_brazos = 2.4
	vida_maxima = 2.0 if fanfarron else 9.0
	pega = 1 if fanfarron else 2
	vida = vida_maxima
	encarnar("lobo")
	_parecer(not fanfarron, TAMANO if fanfarron else 0.95)
	sombra_de_cuerpo("lobo", 0.5 if fanfarron else 1.75).manso = fanfarron


## Cómo se le ve: con la cabeza gacha o enseñando los dientes.
func _parecer(manso: bool, tamano: float) -> void:
	cuerpo.manso = manso
	_tamano = tamano


func _gesto() -> String:
	match estado:
		&"quieto", &"vaga": return "andar" if absf(cuerpo.velocidad) > 0.25 else "reposo"
		&"vuelve", &"ronda", &"huye": return "trote"
		&"aviso", &"carga", &"patina", &"salto": return String(estado)
	return "reposo"


func guardia(_desde: Vector3) -> StringName:
	return &"nada" if aire > 0.4 or (estado == &"carga" and not fanfarron) else &"golpe"


func leido() -> StringName:
	if not fanfarron and estado in [&"ronda", &"patina"]:
		_saltar(-hacia_heroe() * 7.5)
		return &"nada"
	return &"golpe"


func al_herir() -> void:
	if not fanfarron and estado in [&"quieto", &"vaga", &"vuelve"]:
		_sacar_los_dientes()
	elif not fanfarron and estado in [&"ronda", &"aviso"] and Juego.azar.randf() < 0.5:
		_finge = false
		ir(&"aviso")
		t = 0.3


func _sacar_los_dientes() -> void:
	_parecer(false, TAMANO)
	_orbita = atan2(-hacia_heroe().x, -hacia_heroe().z)
	_vuelta = 1.0 if Juego.azar.randf() < 0.5 else -1.0
	suena("grune", 1.2)
	ir(&"ronda")


func calmarse() -> void:
	aire = 0.0
	if not fanfarron:
		_parecer(true, 0.95)
	super()


func _saltar(v: Vector3) -> void:
	_salto = v
	ir(&"salto")


func _piensa(delta: float, d: float) -> void:
	_atras -= delta
	match estado:
		&"quieto", &"vaga":
			vagar(1.3, 5.0, delta)
			_ladeo = sin(paso_a * 9.0) * 0.03
			if fanfarron and d < nota(6.5):
				suena("ruge")
				Juego.sacudir(0.2)
				ir(&"aviso")
			elif not fanfarron and d < 2.6: # se deja acercar; hasta parece que quiere una caricia
				_sacar_los_dientes()
		&"vuelve":
			volver(3.6, delta)
		&"ronda":
			_orbita += _vuelta * 1.15 * delta
			var h := Juego.heroe.global_position
			var meta := h + Vector3(sin(_orbita), 0, cos(_orbita)) * 3.4
			var v := (meta - global_position) * Vector3(1, 0, 1)
			if v.length() > 0.25 and not andar(v.normalized(), 4.6, delta):
				_vuelta = -_vuelta
				_orbita += _vuelta * 0.8
			mirar(hacia_heroe())
			_ladeo = sin(paso_a * 11.0) * 0.04
			if d < 1.5 and _atras <= 0.0 and t > 0.2:
				_atras = 1.1
				_saltar(-hacia_heroe() * 7.5)
			elif t > _piensa_t:
				_piensa_t = Juego.uno_de(0.7, 1.9)
				_finge = Juego.azar.randf() < 0.3
				_seguida = 1 if Juego.azar.randf() < 0.35 + 0.1 * nivel else 0
				if nivel >= 2 and _seguida == 1 and Juego.azar.randf() < 0.5: # hasta tres cargas seguidas
					_seguida = 2
				suena("grune")
				ir(&"aviso")
		&"aviso":
			var dura := 1.15 if fanfarron else 0.6
			var k := minf(1.0, t / dura)
			mirar(hacia_heroe())
			_ancho = Vector2(1 + 0.12 * k, 1 - 0.16 * k)
			_corre.x = -mira * 0.22 * k + (sin(t * 90.0) * 0.03 if k > 0.6 or fanfarron else 0.0)
			if t > dura:
				_carga = hacia_heroe()
				if _finge:
					_vuelta = -_vuelta
					_saltar(_carga.rotated(Vector3.UP, 1.5 * _vuelta) * 7.0)
				else:
					suena("ladra")
					ir(&"carga")
		&"carga":
			_ancho = Vector2(1.2, 0.86)
			_ladeo = mira * 0.08
			var libre := mover(_carga * (8.6 if fanfarron else 11.0) * delta)
			tocar_heroe(1.15, 1.0 if fanfarron else 2.0)
			estela(delta)
			if t > 0.48 or not libre:
				if fanfarron:
					ir(&"aviso")
					t = 0.35
				elif _seguida > 0: # frena y vuelve a cargar sin avisar tanto
					_seguida -= 1
					ir(&"aviso")
					t = 0.28
				else:
					ir(&"patina")
		&"patina":
			var k := maxf(0.0, 1.0 - t / 0.35)
			mover(_carga * 6.0 * k * delta)
			_ladeo = -mira * 0.12 * k
			_ancho = Vector2(1, 0.94 + sin(t * 15.0) * 0.03)
			if t > 1.0:
				_piensa_t = Juego.uno_de(0.6, 1.6)
				_orbita = atan2(-hacia_heroe().x, -hacia_heroe().z)
				ir(&"ronda")
		&"salto":
			var k := t / 0.34
			mover(_salto * delta)
			aire = sin(minf(k, 1.0) * PI) * 0.8
			_ancho = Vector2(0.94, 1.08)
			if k >= 1.0:
				aire = 0.0
				salto_polvo()
				_orbita = atan2(-hacia_heroe().x, -hacia_heroe().z)
				_piensa_t = Juego.uno_de(0.15, 0.9)
				ir(&"ronda")
		&"huye":
			var lejos_de := -hacia_heroe()
			if not andar(lejos_de, 6.5, delta):
				andar(lejos_de.rotated(Vector3.UP, 1.3), 6.5, delta)
			if t > 2.2:
				queue_free()


func rechazada() -> void:
	super()
	ir(&"patina")


func morir() -> void:
	if fanfarron: # no muere: se le cae la fachada
		if estado != &"huye":
			vida = 1.0
			_parecer(true, 0.82)
			suena("gime")
			botin("esencia")
			ir(&"huye")
		else:
			vida = 1.0
		return
	super()


func soltar() -> void:
	botin("esencia")
	botin("esencia")
