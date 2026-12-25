class_name Forjar
extends Node3D
## El favor de Bruno: calentar un hierro, darle forma en el yunque y templarlo. Se hace con la tecla de usar.
## Brasas: el hierro se calienta; pasado de rojo, se quema. Yunque: cada golpe vale según dónde esté la aguja, y solo si aún está caliente.

const GOLPES := 14.0          ## forma que necesita: un golpe en el centro da 2, uno regular, 1
const SE_ENFRIA := 1.0 / 17.0 ## calor que pierde por segundo fuera del fuego
const SE_CALIENTA := 1.0 / 4.5
const CEDE := 0.35            ## por debajo de este calor el hierro no cede
const SE_QUEMA := 1.25
const CENTRO := 0.17          ## medio ancho de la zona buena
const REGULAR := 0.45

var vecino: Vecino
var calor := 0.0
var forma := 0.0
var en_fuego := false
var aguja := 0.0              ## de -1 a 1
var golpes := 0
var buenos := 0
var quemado := 0
var _fase := 0.0
var _hierro := MeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _medidor := MedidorForja.new()
var _fogon := Sitio.new()
var _yunque := Sitio.new()
var _pila := Sitio.new()
var _calidad := 0.0


## Un sitio de la forja donde se puede hacer algo ahora.
class Sitio extends Interactivo:
	var puede := func() -> bool: return false
	var hace := Callable()

	func disponible(quien: Node3D) -> bool:
		return puede.call() and super(quien)

	func usar() -> void:
		hace.call()

	## El golpe del martillo, cuando cae. Lo llama Faena.
	func golpear(_con: String, _hacia: Vector3) -> void:
		get_parent()._cae_el_martillo()

	func entero() -> bool:
		return false   # de uno en uno: hay que volver a pulsar


func _ready() -> void:
	name = "Forjar"
	vecino.yunque = Vector3.INF   # tiene el hombro mal: mira
	var f: Vector3 = Juego.zona.punto(Herreria.FORJA.x, Herreria.FORJA.y)
	for s: Array in [[_fogon, Vector3(-2.3, 0, -1.0), "Meter el hierro en las brasas", 1.5, func() -> bool: return forma < GOLPES, _al_fuego],
			[_yunque, Vector3(Forja.YUNQUE.x, 0, Forja.YUNQUE.z), "Golpear", 1.9, func() -> bool: return not en_fuego and forma < GOLPES, _golpear],
			[_pila, Vector3(2.9, 0, -0.95), "Templar en el agua", 1.9, func() -> bool: return forma >= GOLPES, _templar]]:
		var n: Sitio = s[0]
		n.position = f + s[1]
		n.accion = s[2]
		n.radio = s[3]
		n.puede = s[4]
		n.hace = s[5]
		add_child(n)
	var barra := BoxMesh.new()
	barra.size = Vector3(0.62, 0.05, 0.09)
	_hierro.mesh = barra
	_mat.emission_enabled = true
	_hierro.material_override = _mat
	add_child(_hierro)
	_colocar_hierro()
	_medidor.faena = self
	Favores.pantalla().add_child(_medidor)
	tree_exiting.connect(func() -> void:
		_medidor.queue_free()
		if is_instance_valid(vecino):
			vecino.yunque = f + Forja.YUNQUE)
	Juego.decir("El hierro está frío. Primero, a las brasas.", 4.0)


func _colocar_hierro() -> void:
	var f: Vector3 = Juego.zona.punto(Herreria.FORJA.x, Herreria.FORJA.y)
	_hierro.position = f + (Forja.FUEGO + Vector3(0, 0.06, 0.25) if en_fuego else Forja.YUNQUE + Vector3(0, 0.05, 0))


func _process(delta: float) -> void:
	if Juego.modo != Juego.Modo.JUGANDO:
		return
	if en_fuego:
		calor += SE_CALIENTA * delta
		if calor >= SE_QUEMA:
			_se_quema()
	else:
		calor = maxf(0.0, calor - SE_ENFRIA * delta)
	_fase += delta * (2.3 + golpes * 0.13)
	aguja = sin(_fase)
	_mat.albedo_color = Color(0.3, 0.28, 0.3).lerp(Color(1.0, 0.45, 0.12), clampf(calor, 0, 1))
	_mat.emission = color_de(calor)
	_mat.emission_energy_multiplier = clampf(calor, 0.0, 1.3) * 2.2
	# va tomando forma: más larga y más fina
	var k := clampf(forma / GOLPES, 0.0, 1.0)
	_hierro.scale = Vector3(1.0 + 0.5 * k, 1.0 - 0.45 * k, 1.0 - 0.2 * k)


static func color_de(c: float) -> Color:
	return Color(0.25, 0.02, 0.0).lerp(Color(1.0, 0.42, 0.08), clampf(c, 0, 1)).lerp(Color(1.0, 0.95, 0.75), clampf((c - 1.0) / 0.25, 0, 1))


func _al_fuego() -> void:
	en_fuego = not en_fuego
	_fogon.accion = "Sacar el hierro" if en_fuego else "Meter el hierro en las brasas"
	_colocar_hierro()
	Sonido.en("llama_prende" if en_fuego else "bloqueo", _hierro.global_position, 0.5)


func _se_quema() -> void:
	quemado += 1
	forma = maxf(0.0, forma - 1.0)
	calor = 0.7
	Sonido.en("llama_golpe", _hierro.global_position, 0.8)
	Efectos.chispas(_hierro.global_position, 26, Color(1, 0.9, 0.6), 5.0)
	_al_fuego()
	vecino._decir_al_aire("¡Que se quema!")


func _golpear() -> void:
	if Juego.heroe.faena.activa():
		return
	if calor < CEDE:
		_calidad = -1.0
	else:
		var a := absf(aguja)
		_calidad = 2.0 if a <= CENTRO else 1.0 if a <= REGULAR else 0.0
	Juego.heroe.faena.empezar(_yunque, "martillo")


## El golpe vale por dónde estaba la aguja al pulsar; se nota cuando el martillo llega.
func _cae_el_martillo() -> void:
	var p := _hierro.global_position
	golpes += 1
	_medidor.marca(_calidad)
	if _calidad < 0.0:
		Sonido.en("bloqueo", p, 0.5)
		vecino._decir_al_aire("Está frío. A las brasas.")
		return
	forma = minf(GOLPES, forma + _calidad)
	buenos += int(_calidad == 2.0)
	calor = maxf(0.0, calor - 0.03)
	Sonido.en("pico" if _calidad == 2.0 else "bloqueo", p, 0.4 + 0.25 * _calidad)
	Efectos.chispas(p, 6 + int(_calidad) * 9, Color(1, 0.7, 0.25), 3.0 + _calidad)
	Juego.sacudir(0.05 + 0.04 * _calidad)
	if forma >= GOLPES:
		Juego.decir("Ya tiene forma. Al agua, antes de que se enfríe.", 4.0)


func _templar() -> void:
	Sonido.en("salpicar", _pila.global_position, 0.8)
	Efectos.polvo(_pila.global_position + Vector3.UP * 0.8, 30, 0.7, 0.9, 1.8, Color(0.9, 0.93, 0.96))
	var tibia := calor < 0.12   # se dejó enfriar sola: no templa
	var arte := buenos / maxf(1.0, golpes)
	if arte >= 0.55 and quemado == 0 and not tibia:
		Partida.herramientas.hacha.uso = 0.0
		Partida.herramientas.pico.uso = 0.0
		Favores.acabar("bruno", ["...", "Esto lo podría haber firmado yo. Y no se lo digo a nadie.", "Trae tus herramientas, que te las dejo como nuevas. Con el brazo bueno."], 3, {"moneda": 12, "hierro": 2})
	elif arte >= 0.25 and not tibia:
		Favores.acabar("bruno", ["Corta, pincha y no se dobla. Es una hoja.", "Has pasado calor por mí. Toma."], 2, {"moneda": 8})
	else:
		Favores.acabar("bruno", ["Bueno. Como cuchillo no. Como pisapapeles, tampoco.", "Pero te has quedado hasta el final, y eso vale. Toma, por el sudor."], 1, {"moneda": 4})


## La aguja, el calor y la forma que lleva la hoja, encima del yunque.
class MedidorForja extends Control:
	const ANCHO := 380.0
	var faena: Forjar
	var _golpe := 0.0
	var _ultimo := 0.0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func marca(c: float) -> void:
		_ultimo = c
		_golpe = 1.0

	func _process(delta: float) -> void:
		_golpe = maxf(0.0, _golpe - delta * 2.5)
		position = Vector2(get_viewport_rect().size.x / 2.0, 170.0)
		queue_redraw()

	func _barra(y: float, alto: float) -> Rect2:
		var r := Rect2(-ANCHO / 2.0, y, ANCHO, alto)
		draw_rect(r.grow(5), Color(0.09, 0.07, 0.1, 0.92))
		draw_rect(r.grow(3), Color(0.55, 0.4, 0.26))
		draw_rect(r, Color(0.16, 0.11, 0.13))
		return r

	func _draw() -> void:
		if not is_instance_valid(faena):
			return
		var medio := ANCHO / 2.0
		# calor: hay que sacarlo antes de la raya blanca
		var r := _barra(-52, 16)
		draw_rect(Rect2(r.position, Vector2(ANCHO * clampf(faena.calor / Forjar.SE_QUEMA, 0, 1), 16)), Forjar.color_de(faena.calor).lightened(0.15))
		for marca_en: float in [Forjar.CEDE, 1.05]:
			draw_rect(Rect2(r.position.x + ANCHO * marca_en / Forjar.SE_QUEMA - 1.5, -56, 3, 24), Color(1, 0.95, 0.85))
		# la aguja
		r = _barra(-14, 28)
		var vale := faena.calor >= Forjar.CEDE and not faena.en_fuego
		var apaga := 1.0 if vale else 0.35
		draw_rect(Rect2(-medio * Forjar.REGULAR, -14, ANCHO * Forjar.REGULAR, 28), Color(0.62, 0.42, 0.22) * apaga)
		draw_rect(Rect2(-medio * Forjar.CENTRO, -14, ANCHO * Forjar.CENTRO, 28), Color(1.0, 0.8, 0.32) * apaga)
		if not faena.en_fuego:
			draw_rect(Rect2(faena.aguja * medio - 3, -20, 6, 40), Color(1, 0.97, 0.9))
		if _golpe > 0.0:
			var c := Color(1, 0.9, 0.5) if _ultimo == 2.0 else Color(0.9, 0.6, 0.3) if _ultimo == 1.0 else Color(0.5, 0.5, 0.6)
			c.a = _golpe
			draw_rect(r.grow(8.0 * _golpe), c, false, 4.0)
		# la forma
		var n := int(Forjar.GOLPES)
		for i in n:
			var hecho := i < int(faena.forma)
			draw_rect(Rect2(-medio + i * ANCHO / n + 4, 32, ANCHO / n - 8, 10), Color(0.09, 0.07, 0.1, 0.92))
			draw_rect(Rect2(-medio + i * ANCHO / n + 6, 34, ANCHO / n - 12, 6), Color(0.75, 0.86, 0.95) if hecho else Color(0.3, 0.26, 0.3))
