class_name Madre
extends MiniJefe
## Una babosa enorme. Al herirla se parte: suelta crías que vuelven a ella para que se las trague y crezca otra vez.
## Mientras quede una cría suelta, la espada rebota en ella. Pegarle solo a la madre no acaba nunca.

const MASA := 8

var masa := MASA
var crias: Array[Cria] = []
var _dano := 0.0
var _salto := Vector3.ZERO
var _dura := 0.6
var _amago := false
var _espera := 0.8
var _tiembla := 0.0
var _traga := 0.0


func _preparar() -> void:
	nombre = "La Madre"
	vida_maxima = MASA
	vida = vida_maxima
	_talla()


func _talla() -> void:
	encarnar("babosa", 1.1 + masa * 0.32)
	_blando = true
	radio = 0.6 + masa * 0.11
	alto_brazos = 2.0 + masa * 0.4


func _sueltas() -> int:
	crias = crias.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.viva())
	return crias.size()


func guardia(_desde: Vector3) -> StringName:
	if aire > 0.8 or estado in [&"llega", &"marcha"]:
		return &"nada"
	if _sueltas() > 0:
		_tiembla = 0.4
		return &"bloqueo"
	return &"golpe"


func herir(dano: float, _desde: Vector3) -> void:
	_blanco = 0.14
	_dano += dano
	if not despierta():
		enfadar()
	if _dano < Asaltos.ajustes.aguante_madre:
		return
	_dano = 0.0
	if masa <= 2:
		vida = 0.0
		Sonido.tocar("babosa_muere", 1.2)
		Efectos.chispas(global_position + Vector3.UP, 50, Color(0.4, 1.0, 0.4), 8.0)
		morir()
		return
	masa -= 2
	vida = masa
	_talla()
	Sonido.tocar("babosa_muere", 1.2)
	Efectos.chispas(global_position + Vector3.UP, 30, Color(0.4, 1.0, 0.4), 7.0)
	var huye := -hacia_heroe()
	for lado: float in [-1.0, 1.0]:
		var c := Cria.new()
		c.madre = self
		c.sale = huye.rotated(Vector3.UP, lado * Juego.uno_de(1.5, 2.2))
		crias.append(c)
		c.position = position
		get_parent().add_child(c)
		Capas.separar_vivo(c)
	_saltar(huye, 7.5, 0.7)


## Una cría ha vuelto.
func tragar() -> void:
	masa = mini(MASA, masa + 1)
	vida = masa
	_traga = 0.5
	_talla()
	Sonido.tocar("salpicar", 0.8)
	Sonido.tocar("madre_burbujea", 0.8)


func por_objeto(desde: Vector3, pesado: bool) -> void:
	if _sueltas() == 0:
		super(desde, pesado)
	else:
		_tiembla = 0.4


func _saltar(dir: Vector3, metros: float, dura: float) -> void:
	_dura = dura
	alto_brazos = 4.6 + masa * 0.4   # la cámara se abre para que quepa el salto
	_salto = dir * metros / dura
	mirar(dir)
	ir(&"salta")


func calmarse() -> void:
	aire = 0.0
	super()


func _piensa(delta: float, d: float) -> void:
	_tiembla = maxf(0.0, _tiembla - delta)
	_traga = maxf(0.0, _traga - delta)
	if not _comun(delta, d):
		_pelear(d, delta)
	_ancho.x += sin(_reloj * 40.0) * 0.12 * _tiembla * 2.0 + _traga * 0.5 + sin(_reloj * 2.6) * 0.03
	_ancho.y -= sin(_reloj * 40.0) * 0.1 * _tiembla * 2.0 + _traga * 0.3 + sin(_reloj * 2.6) * 0.03


func _pelear(d: float, delta: float) -> void:
	match estado:
		&"ronda":
			mirar(hacia_heroe())
			if t > _espera:
				_amago = Juego.azar.randf() < 0.28
				Sonido.tocar("aviso_pisoton", 0.45)
				ir(&"encoge")
		&"encoge":
			var dura := 0.5 if masa > 3 else 0.38
			var k := minf(1.0, t / dura)
			_ancho = Vector2(1 + 0.32 * k, 1 - 0.4 * k)
			if t > dura:
				if _amago: # parece que salta y se queda: salta cuando ya te has movido
					_amago = false
					_ancho = Vector2(0.9, 1.12)
					if t > dura + 0.35:
						t = dura * 0.45
					return
				Sonido.tocar("pisada_grande")
				_saltar(hacia_heroe(), clampf(d, 0.5, 7.0), 0.62)
		&"salta":
			var k := t / _dura
			mover(_salto * delta, true)
			aire = sin(minf(1.0, k) * PI) * (2.6 if masa > 3 else 1.8)
			_ancho = Vector2(0.84, 1.2) if k < 0.6 else Vector2(1.0, 1.0)
			if k >= 1.0:
				aire = 0.0
				alto_brazos = 2.0 + masa * 0.4
				_caer()
				_espera = Juego.uno_de(0.75, 1.3) if _sueltas() == 0 else Juego.uno_de(0.45, 0.8)
				ir(&"ronda")


func _caer() -> void:
	salto_polvo()
	Efectos.polvo(global_position, 12, 1.0, 0.6)
	Sonido.tocar("impacto", 0.4 + masa * 0.08)
	Juego.sacudir(0.1 + masa * 0.05)
	tocar_heroe(radio + 0.45, 2.0 if masa > 3 else 1.0)
	if masa > 3:
		Efectos.onda(global_position, 4.2, 7.0)


func morir() -> void:
	for c in crias:
		if is_instance_valid(c) and c.viva():
			c.morir()
	super()


## Un trozo de la madre. Sale despedido, da un rodeo y vuelve con ella.
class Cria extends Bicho:
	var madre: Madre
	var sale := Vector3.BACK
	var _rodeo := 1.0
	var _gira := 1.0
	var _atasco := 0.0

	func _preparar() -> void:
		nombre = "Cría"
		vida_maxima = 0.5
		vida = vida_maxima
		radio = 0.5
		encarnar("babosa", 0.85)
		_blando = true
		_rodeo = Juego.uno_de(0.9, 2.2)
		_gira = 1.0 if Juego.azar.randf() < 0.5 else -1.0
		ir(&"sale")

	func despierta() -> bool:
		return false

	func guardia(_desde: Vector3) -> StringName:
		return &"golpe"

	func _piensa(delta: float, _d: float) -> void:
		if not is_instance_valid(madre) or not madre.viva():
			morir()
			return
		var va := (madre.global_position - global_position) * Vector3(1, 0, 1)
		var salto := fmod(t, 0.42) / 0.42
		aire = sin(salto * PI) * 0.45
		_ancho = Vector2(0.88, 1.14) if salto < 0.5 else Vector2(1.08, 0.92)
		match estado:
			&"sale":
				aire = sin(minf(1.0, t / 0.5) * PI) * 1.4
				mover(sale * 7.0 * delta, true)
				if t > 0.5:
					ir(&"rodea")
			&"rodea":
				andar(va.normalized().rotated(Vector3.UP, 1.5 * _gira), 3.6, delta)
				if t > _rodeo:
					ir(&"vuelve")
			&"vuelve":
				var libre := andar(va.normalized().rotated(Vector3.UP, _gira if _atasco > 0.0 else 0.0), 3.1, delta)
				_atasco = 0.6 if not libre else _atasco - delta
				if va.length() < madre.radio + 0.2 and madre.aire < 0.6:
					madre.tragar()
					Efectos.chispas(global_position + Vector3.UP * 0.5, 14, Color(0.4, 1.0, 0.4), 4.0)
					vida = 0.0
					queue_free()

	func soltar() -> void:
		pass
