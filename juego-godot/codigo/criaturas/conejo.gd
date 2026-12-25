class_name Conejo
extends Bicho
## Un conejo. O algo que ha aprendido a parecerlo.

var bestia := false
var _cerca := 0.0
var _de := Vector3.ZERO
var _a := Vector3.ZERO
var _saltos := 0
var _anda := 0.0                  ## sigue botando un momento después de pararse


func _preparar() -> void:
	nombre = "Conejo"
	voz = "conejo"
	radio = 0.35
	vida_maxima = 0.5
	vida = vida_maxima
	correa = 14.0
	encarnar("conejo", 0.85)


func despierta() -> bool:
	return bestia and super()


func recibir_espada(dano: float, desde: Vector3) -> StringName:
	if bestia and estado in [&"quieto", &"vaga"]:
		_descubrirse()
		return &"golpe"
	return super(dano, desde)


func herir(dano: float, desde: Vector3) -> void:
	if bestia and estado in [&"quieto", &"vaga"]:
		_descubrirse()
	else:
		super(dano, desde)


func _descubrirse() -> void:
	encarnar("palida", 0.9)
	radio = 1.0
	alto_brazos = 3.4
	peso_camara = 0.45
	vida_maxima = 16.0
	pega = 3
	vida = vida_maxima
	voz = "palida"
	suena("nace", 1.2)
	Juego.sacudir(0.5)
	Efectos.polvo(global_position, 22, 1.4, 0.8)
	ir(&"nace")


func calmarse() -> void:
	aire = 0.0
	if not bestia:
		return
	radio = 0.35
	voz = "conejo"
	encarnar("conejo", 0.85)
	ir(&"vuelve")


func guardia(_desde: Vector3) -> StringName:
	return &"nada" if aire > 0.6 else &"golpe"


func leido() -> StringName: # harta de golpes, salta ya
	if estado in [&"clavada", &"anda"]:
		_saltos = 0
		_agacharse()
	return &"golpe"


func _agacharse() -> void:
	ir(&"agacha")
	suena("grune")


func _gesto() -> String:
	match estado:
		&"quieto", &"vaga":
			return "mira" if bestia else "corre" if _anda > 0.0 else "reposo"
		&"vuelve":
			return "corre"
		&"anda":
			return "andar"
	return estado


func _piensa(delta: float, d: float) -> void:
	var r := sin(_reloj * 2.6 + casa.x) * 0.035
	match estado:
		&"quieto", &"vaga":
			_ancho = Vector2(1 - r, 1 + r)
			if bestia: # se queda quieto y te mira demasiado
				mirar(hacia_heroe())
				_cerca = _cerca + delta if d < 1.9 else maxf(0.0, _cerca - delta)
				_corre.x = sin(_reloj * 80.0) * 0.02 if _cerca > 0.7 else 0.0
				if _cerca > 1.7:
					_descubrirse()
			elif d < 3.4:
				var v := -hacia_heroe()
				if not andar(v, 5.4, delta):
					andar(v.rotated(Vector3.UP, 1.4), 5.4, delta)
				aire = absf(sin(paso_a * 11.0)) * 0.3
			else:
				aire = 0.0
				vagar(1.5, 3.0, delta)
				if _meta != Vector3.INF and _meta.distance_to(global_position) > 0.4:
					aire = absf(sin(paso_a * 9.0)) * 0.16
		&"vuelve":
			volver(4.0, delta)
		&"nace":
			var k := maxf(0.0, 1.0 - t / 0.5)
			_ancho = Vector2(1 - 0.4 * k, 1 + 0.45 * k)
			if t > 0.9:
				ir(&"anda")
		&"anda":
			_ancho = Vector2(1 - r, 1 + r * 1.4)
			if d > 1.8:
				andar(hacia_heroe(), 2.0, delta)
				_ladeo = sin(paso_a * 6.0) * 0.05
			if t > 1.1:
				_saltos = [0, 0, 1, 2][Juego.azar.randi_range(0, 3)]
				_agacharse()
		&"agacha":
			var dura := 0.42 if _saltos >= 0 else 0.3
			_ancho = Vector2(1 + 0.22 * t / dura, 1 - 0.27 * t / dura)
			mirar(hacia_heroe())
			if t > dura:
				_de = global_position
				_a = Juego.heroe.global_position
				if Juego.azar.randf() < 0.35: # adivina hacia dónde vas
					_a += Juego.heroe.velocity * Vector3(0.45, 0, 0.45)
				Efectos.aviso_circulo(_a, 1.7, 0.62)
				ir(&"vuela")
		&"vuela":
			var k := minf(1.0, t / 0.62)
			var p := _de.lerp(_a, k)
			mover((p - global_position) * Vector3(1, 0, 1), true)
			aire = sin(k * PI) * 2.6
			_ancho = Vector2(0.86, 1.18)
			_ladeo = mira * 0.12
			if k >= 1.0:
				aire = 0.0
				salto_polvo()
				Sonido.en("impacto", global_position, 0.8)
				Juego.sacudir(0.35)
				Efectos.grava(global_position, 14, 5.0)
				Juego.destrozar(global_position + Vector3.UP * 0.6, 1.3, Vector3.UP * 2.0)
				tocar_heroe(1.75, 2.0)
				if _saltos > 0:
					_saltos -= 1
					_agacharse()
				else:
					ir(&"clavada")
		&"clavada":
			_ladeo = sin(t * 5.0) * 0.08
			_ancho = Vector2(1, 0.94 + sin(t * 16.0) * 0.03)
			if t > 1.35:
				ir(&"anda")


func _tras_dibujar(delta: float) -> void:
	_anda = 0.15 if aire > 0.05 else maxf(0.0, _anda - delta)
	if cuerpo is CuerpoConejo:
		cuerpo.brinco = clampf(aire / 0.3, 0.0, 1.0)
	# de vez en cuando, un brillo rojo en el ojo
	if bestia and estado in [&"quieto", &"vaga"]:
		_piel.set_shader_parameter(&"golpe", 0.25 if fmod(_reloj, 3.7) < 0.09 or (_cerca > 0.7 and fmod(_reloj, 0.3) < 0.1) else 0.0)


func soltar() -> void:
	if bestia:
		for i in 2:
			botin("cristal")
