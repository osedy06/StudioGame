class_name Apagaluces
extends MiniJefe
## Un murciélago gigante. Solo viene de noche y en el aire no hay espada que lo alcance.
## La luz lo ciega: si se tira en picado y hay un farol encendido cerca, se estampa contra él y se queda en el suelo.
## El farol se rompe, así que hay que buscar otro. Al amanecer se va.

const LUZ := 2.4                   ## a qué distancia de un farol se deslumbra al picar

var _fase := 0.0
var _turno := 1.6
var _pica := Vector3.ZERO
var _recibido := 0.0
var _amago := false


func _preparar() -> void:
	nombre = "La Apagaluces"
	vida_maxima = Asaltos.ajustes.vida_apagaluces
	vida = vida_maxima
	radio = 0.9
	alto_brazos = 4.6
	vuela = 1.4
	correa = 34.0
	aire = vuela
	encarnar("murcielago", 3.1)


func _gesto() -> String:
	match estado:
		&"apunta", &"pica": return String(estado)
		&"caida": return "aturdido"
	return "reposo"


func guardia(_desde: Vector3) -> StringName:
	if estado in [&"caida", &"asedia"]:
		return &"golpe"
	return &"nada"


func al_herir() -> void:
	super()
	_empuje = Vector3.ZERO
	if estado == &"caida":
		_recibido += 1.0
		if _recibido >= 5.0:
			_levantarse()


## En el aire, un buen golpe no la hiere, pero la tira al suelo.
func por_objeto(desde: Vector3, pesado: bool) -> void:
	if estado in [&"caida", &"asedia"]:
		super(desde, pesado)
	elif pesado:
		_recibido = 2.0
		Sonido.tocar("impacto", 0.7)
		ir(&"caida")


func enfadar() -> void:
	Sonido.tocar("apaga_chilla", 0.8)
	_fase = atan2(-hacia_heroe().x, -hacia_heroe().z)
	ir(&"ronda")


func _levantarse() -> void:
	_recibido = 0.0
	_turno = Juego.uno_de(1.4, 2.2)
	Sonido.tocar("esquiva")
	Efectos.polvo(global_position, 12, 1.0, 0.6)
	ir(&"ronda")


## El farol encendido más cercano a un punto, si alumbra hasta ahí.
static func farol_cerca(p: Vector3, alcance := LUZ) -> Figura:
	var mejor: Figura = null
	if not Ambiente.es_de_noche():
		return null
	for f in Juego.zona.get_tree().get_nodes_in_group(&"de_noche"):
		if f is Figura and f.rompible and not f.roto:
			var d := Vector2(f.global_position.x - p.x, f.global_position.z - p.z).length()
			if d < alcance and absf(f.global_position.y - p.y) < 2.0:
				alcance = d
				mejor = f
	return mejor


func _piensa(delta: float, d: float) -> void:
	_ancho.y = 0.7 if int(_reloj * (18.0 if estado == &"apunta" else 7.0)) % 2 else 1.06
	if not Ambiente.es_de_noche() and estado != &"marcha":
		Sonido.tocar("apaga_chilla", 0.6)
		ir(&"marcha")
		ahuyentada.emit()
		return
	if _comun(delta, d):
		return
	match estado:
		&"ronda":
			_fase += 0.95 * delta
			var h := Juego.heroe.global_position
			var v := (h + Vector3(sin(_fase) * 5.2, 0, cos(_fase) * 3.8) - global_position) * Vector3(1, 0, 1)
			if v.length() > 0.2:
				mover(v.normalized() * minf(6.0, v.length() * 3.0) * delta, true)
			mirar(hacia_heroe())
			aire = lerpf(aire, 3.1 + sin(_reloj * 3.0) * 0.2, 1.0 - exp(-4.0 * delta))
			_turno -= delta
			if _turno <= 0.0 and d < 9.0:
				_amago = Juego.azar.randf() < 0.25
				Sonido.tocar("apaga_chilla", 0.6)
				ir(&"apunta")
		&"apunta":
			# si el héroe está a la luz, duda más y aparta la cara
			var molesta := farol_cerca(Juego.heroe.global_position, 3.6) != null
			aire = lerpf(aire, 3.9, 1.0 - exp(-6.0 * delta))
			mirar(-hacia_heroe() if molesta and fmod(t, 0.3) < 0.15 else hacia_heroe())
			_corre.x = sin(t * 60.0) * 0.05
			if t > (1.05 if molesta else 0.7):
				if _amago:
					_turno = 0.5
					_fase += PI
					ir(&"ronda")
					return
				_pica = hacia_heroe() * clampf(d + 1.6, 3.0, 9.5) / 0.6
				Sonido.tocar("aviso_ya", 0.5)
				ir(&"pica")
		&"pica":
			mover(_pica * delta, true)
			aire = lerpf(3.9, 0.35, minf(1.0, t / 0.4))
			_ladeo = mira * 0.5
			estela(delta)
			var luz := farol_cerca(global_position)
			if luz and aire < 2.2:
				_estamparse(luz)
				return
			if aire < 1.3:
				tocar_heroe(1.35, 2.0)
			if t > 0.75:
				_turno = Juego.uno_de(0.9, 1.9)
				_fase = atan2(-hacia_heroe().x, -hacia_heroe().z)
				ir(&"ronda")
		&"caida":
			aire = maxf(0.0, aire - 9.0 * delta)
			_ancho.y = 0.72 + absf(sin(t * 12.0)) * 0.12
			_ladeo = sin(t * 8.0) * 0.3
			if t > 3.0:
				_levantarse()


func _estamparse(f: Figura) -> void:
	_recibido = 0.0
	Efectos.destello(f.global_position + Vector3.UP * 2.0, Color(1, 0.85, 0.5), 9.0, 0.5, 14.0)
	Efectos.chispas(f.global_position + Vector3.UP * 2.0, 40, Color(1, 0.8, 0.4), 9.0)
	f.romper(_pica * 0.4)
	farol_roto.emit(f)
	Sonido.tocar("impacto", 0.8)
	Sonido.tocar("dano", 0.5)
	Juego.sacudir(0.4)
	ir(&"caida")

