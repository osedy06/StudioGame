class_name MiniJefe
extends Bicho
## Base de los monstruos que atacan Robleda. Llegan, golpean una casa y solo la dejan si el héroe los distrae;
## si se aleja, vuelven a ella. Cada uno pelea a su manera en su archivo.

signal ahuyentada               ## se va sin que la maten, y eso también es defender
signal farol_roto(farol: Figura)

const TRANQUILOS := [&"quieto", &"llega", &"asedia", &"marcha"]

var pared := Vector3.ZERO       ## lo que golpea
var alerta := 7.0               ## a qué distancia deja la casa y va a por el héroe
var vuela := 0.0                ## a qué altura golpea
var _golpe_casa := 0.0
var _dado := false
var _objeto := -9.0            ## último barril o caja que le dio


func _ready() -> void:
	super()
	peso_camara = 0.6
	pega = dano_fuerte()
	correa = maxf(correa, 24.0)
	duerme_lejos = 999.0   # la casa cae aunque el héroe esté en la otra punta


## Sus trucos ya están medidos: no crece.
func _crece() -> bool:
	return false


func despierta() -> bool:
	return viva() and not estado in TRANQUILOS


## Tienen su truco: parar a tiempo no se lo salta. Quien carga y choca con la guardia ya se queda abierto él solo.
func descolocar(_segundos: float) -> bool:
	return false


func musica() -> String:
	return "asalto"


func calmarse() -> void:
	ir(&"asedia")


## Deja la casa y empieza a pelear.
func enfadar() -> void:
	ir(&"ronda")


func al_herir() -> void:
	if not despierta():
		enfadar()


## Un barril o una caja hace daño, pero no se le puede enterrar en trastos: uno cada poco.
func golpe_de_objeto(_d: float, desde: Vector3, pesado := true) -> void:
	if not viva() or _reloj - _objeto < 0.9 or estado in [&"llega", &"marcha"]:
		return
	_objeto = _reloj
	por_objeto(desde, pesado)


func por_objeto(desde: Vector3, pesado: bool) -> void:
	herir(2.0 if pesado else 0.7, desde)


## Lo que hacen todos cuando no pelean. Devuelve verdadero si ya ha decidido.
func _comun(delta: float, d: float) -> bool:
	match estado:
		&"quieto":
			ir(&"asedia")
		&"llega":
			var k := minf(1.0, t / 0.7)
			aire = lerpf(11.0, vuela, k * k)
			_ancho = Vector2(0.86, 1.16)
			if k >= 1.0:
				aire = vuela
				salto_polvo()
				Efectos.polvo(global_position, 18, 1.3, 0.8)
				_oir("impacto", 1.0)
				if d < 16.0:
					Juego.sacudir(0.5)
				ir(&"asedia")
		&"asedia":
			_asediar(delta, d)
		&"marcha":
			var k := minf(1.0, t / 0.9)
			aire = lerpf(vuela, 13.0, k * k)
			_ancho = Vector2(0.86, 1.16)
			if k >= 1.0:
				queue_free()
		_:
			return false
	return true


func _asediar(delta: float, d: float) -> void:
	aire = lerpf(aire, vuela, 1.0 - exp(-5.0 * delta))
	var v := (casa - global_position) * Vector3(1, 0, 1)
	if v.length() > 1.0:
		_golpe_casa = 0.0
		if t > 9.0 and d > 12.0: # se quedó atascada
			global_position = casa
		andar(v.normalized(), 4.2, delta)
	else:
		mirar(pared - global_position)
		_golpe_casa += delta
		var k := fmod(_golpe_casa, 1.7) / 1.7
		if k < 0.7: # coge impulso
			_dado = false
			_ancho = Vector2(1.0 + 0.12 * k, 1.0 - 0.16 * k)
		else:
			var g := sin((k - 0.7) / 0.3 * PI)
			_corre.y = 0.4 * g
			_corre.z = -0.9 * g
			_ancho = Vector2(1.0 - 0.1 * g, 1.0 + 0.14 * g)
			if k > 0.82 and not _dado:
				_dado = true
				_oir("madera", 1.0)
				_oir("impacto", 0.6)
				if d < 30.0:
					Efectos.polvo(pared + Vector3(Juego.uno_de(-0.8, 0.8), 1.2 + vuela, 0.4), 6, 0.6, 0.5)
					Efectos.grava(pared + Vector3(0, 1.4 + vuela, 0.4), 5, 4.0, Color(0.5, 0.42, 0.34))
				if d < 14.0:
					Juego.sacudir(0.16)
	if d < alerta and t > 0.5:
		enfadar()


## Entre golpe y golpe a la casa: el último ya ha dado y aún no coge impulso para otro.
func acaba_de_golpear() -> bool:
	return estado == &"asedia" and _dado


## Suena más flojo cuanto más lejos.
func _oir(que: String, fuerza: float) -> void:
	var v := fuerza * clampf(1.15 - lejos() / 42.0, 0.0, 1.0)
	if v > 0.03:
		Sonido.tocar(que, v)


func humo(donde: Vector3, cuanto := 12, color := Color(0.55, 0.55, 0.68)) -> void:
	Efectos.polvo(donde + Vector3.UP * 0.9, cuanto, 0.9, 0.8, 1.4, color)


func soltar() -> void:
	for i in 3:
		botin("esencia")
	botin("cristal")
