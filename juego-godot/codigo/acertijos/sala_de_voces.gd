class_name SalaDeVoces
extends Node3D
## Una luz canta, y cinco cristales contestan a la espada. Hay que devolverle su canto, que
## se alarga en cada ronda; un fallo repite solo esa ronda. La bola se pone verde al acertar y roja al fallar. La altura a la que salta la luz es
## la nota, así que también se puede resolver sin sonido. El tamaño de un cristal no dice cómo suena.

const SITIO := [3, 1, 0, 4, 2]         ## qué cristal (por tamaño) hay en cada sitio, de izquierda a derecha
const ALTOS := [0.9, 1.25, 1.6, 2.0, 2.45]

var ancho := 3.0                       ## metros entre cristales
var luz_en := Vector3(6, 0, -4.4)      ## dónde canta la luz, medido desde el primer cristal
var sala := Rect2()                    ## la sala, en metros del mundo: la luz solo canta con alguien dentro
const NORMAL := Color(1.0, 0.92, 0.7)
const BIEN := Color(0.12, 0.95, 0.25)
const MAL := Color(1.0, 0.08, 0.05)

var ronda := 0
var _d := {}
var _tinte: Tween
var _cristales := []                   ## por sitio: figura
var _luz: OmniLight3D
var _bola: MeshInstance3D
var _t := 0.0
var _toca := -1
var _van := []                         ## notas del jugador hasta ahora
var _calla := 1.0
var _olvida := 0.0
var _golpe_visto := {}


func _ready() -> void:
	add_to_group(&"cambia_en_cada_vida")
	_d = Enigmas.voces(Partida.vida)
	for i in SITIO.size():
		var f := Figura.new()
		f.dibujo = load("res://arte/objetos/cristal.png")
		f.relieve = load("res://arte/objetos/cristal_relieve.png")
		f.alto = ALTOS[SITIO[i]]
		f.radio_choque = 0.4
		f.position = lugar(i)
		add_child(f)
		_cristales.append(f)
	_bola = MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.2
	b.height = 0.4
	b.material = Piezas.brillante(NORMAL, 2.5)
	_bola.mesh = b
	_bola.position = luz_en + Vector3.UP
	add_child(_bola)
	_luz = Piezas.foco(Color(1.0, 0.88, 0.6), 1.2, 9.0)
	_bola.add_child(_luz)
	if Enigmas.resuelto("voces"):
		_pintar(BIEN)


func canto() -> Array:
	return _d.cantos[mini(ronda, _d.cantos.size() - 1)]


## Cambia el color de la bola; si se da un tiempo, después vuelve al suyo.
func _pintar(c: Color, dura := 0.0) -> void:
	if _tinte:
		_tinte.kill()
	_poner_color(c)
	if dura > 0.0:
		_tinte = create_tween()
		_tinte.tween_interval(dura)
		_tinte.tween_callback(_poner_color.bind(NORMAL))


func _poner_color(c: Color) -> void:
	var m: StandardMaterial3D = _bola.mesh.material
	m.albedo_color = c
	m.emission = c
	m.emission_energy_multiplier = 2.5 if c == NORMAL else 1.0
	_luz.light_color = Color(1.0, 0.88, 0.6) if c == NORMAL else c


func lugar(i: int) -> Vector3:
	return Vector3(i * ancho, 0, [0.0, -1.0, -1.4, -1.0, 0.0][i])


## Altura a la que salta la luz con cada nota.
static func alto(nota: int) -> float:
	return 1.0 + nota * 0.62


func nota_de(sitio: int) -> int:
	return _d.tono[SITIO[sitio]]


func _process(delta: float) -> void:
	var h := Juego.heroe
	if not is_instance_valid(h) or Juego.modo != Juego.Modo.JUGANDO:
		return
	_luz.light_energy = move_toward(_luz.light_energy, 0.8, delta * 6.0)
	if Enigmas.resuelto("voces"):
		_bola.position.y = 2.2 + sin(Time.get_ticks_msec() * 0.0015) * 0.3
	if not sala.has_point(Vector2(h.global_position.x, h.global_position.z)):
		_toca = -1
		_calla = 0.8
		_van.clear()
		return
	_escuchar_espada(h)
	if Enigmas.resuelto("voces"):
		return
	_olvida -= delta
	if _olvida <= 0.0:
		_van.clear()
	_calla -= delta
	if _calla > 0.0:
		_bola.position.y = move_toward(_bola.position.y, 0.7, delta * 1.5)
		return
	_t -= delta
	if _t <= 0.0:
		_toca += 1
		if _toca >= canto().size():
			_toca = -1
			_calla = AjustesAcertijos.leer().descanso_canto
			return
		_t = AjustesAcertijos.leer().nota_dura
		_saltar(canto()[_toca], _bola.position * Vector3(1, 0, 1))
		_luz.light_energy = 3.5
		create_tween().tween_property(_bola, "position:y", alto(canto()[_toca]), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _saltar(nota: int, donde: Vector3) -> void:
	Sonido.tocar("nota_%d" % nota, 0.9, 0.0)
	Efectos.chispas(to_global(donde) + Vector3.UP * alto(nota), 10, Color(1.0, 0.9, 0.6), 2.5)


## Un golpe de espada cuenta una vez y para un solo cristal, el que está más de frente.
func _escuchar_espada(h: Heroe) -> void:
	if h._golpe.is_empty() or not h._golpe.hecho or is_same(h._golpe, _golpe_visto):
		return
	_golpe_visto = h._golpe
	var mejor := -1
	var nota := 2.4
	for i in _cristales.size():
		var d: Vector3 = (_cristales[i].global_position - h.global_position) * Vector3(1, 0, 1)
		if d.length() < nota and h.adelante().dot(d.normalized()) > 0.3:
			nota = d.length()
			mejor = i
	if mejor >= 0:
		tocar(mejor)


func tocar(sitio: int) -> void:
	var n := nota_de(sitio)
	var p := lugar(sitio)
	_saltar(n, p)
	var chispa := Piezas.caja(Vector3(0.24, 0.24, 0.24), Piezas.brillante(Color(1.0, 0.92, 0.7), 2.5))
	chispa.position = p + Vector3(0, 0.3, 0.5)
	add_child(chispa)
	var t := create_tween()
	t.tween_property(chispa, "position:y", alto(n), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.5)
	t.tween_callback(chispa.queue_free)
	if Enigmas.resuelto("voces"):
		return
	_toca = -1
	_calla = 4.5
	_olvida = 6.0
	_van.append(n)
	if _van != canto().slice(0, _van.size()):
		_van.clear()
		_calla = 2.0
		_pintar(MAL, 1.6)
		Sonido.tocar("llama_apaga", 0.7)
		_luz.light_energy = 3.0
	elif _van.size() < canto().size():
		_pintar(BIEN, 0.45)
	elif ronda + 1 < _d.cantos.size():
		ronda += 1
		_van.clear()
		_calla = 2.6
		_pintar(BIEN, 2.0)
		_luz.light_energy = 3.0
		Sonido.tocar("llama_prende", 0.8)
		Efectos.chispas(_bola.global_position, 24, BIEN, 5.0)
	else:
		Piezas.resolver("voces")
		_pintar(BIEN)
		Efectos.chispas(_bola.global_position, 40, Color(1.0, 0.9, 0.6), 7.0)
