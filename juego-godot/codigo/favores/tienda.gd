class_name Despacho
extends Node3D
## El favor de Rosa: atender su puesto. Cada cliente pide algo sin decir su nombre, paga y hay que devolverle lo justo.
## Alguno trae una moneda que no es buena. Lo que se quede el héroe, Rosa lo sabrá: cuenta las monedas dos veces.

const CAMINO: Array[Vector2] = [Vector2(24.6, 19.0), Vector2(24.6, 12.9)]
const PRECIOS := {"cuerda": 4, "anzuelos": 3, "vela": 2, "castañas": 1, "jabón": 3, "pan": 2}
const PIDE := {
	"nico": [["cuerda", "Algo largo. Que aguante un tirón y no se queje del agua."], ["anzuelos", "Algo pequeño y torcido. Los peces no lo ven hasta que es tarde."]],
	"emi": [["vela", "Algo que se coma a sí mismo para que yo vea."], ["castañas", "Eso que, si no lo pinchas antes de asarlo, te lo recuerda."]],
	"ines": [["jabón", "Algo que mengua cuanto más trabaja. Como yo."], ["vela", "Lo que se le lleva a quien ya no necesita ver."]],
	"bruno": [["pan", "Lo de ayer. Cuanto más duro, mejor para la sopa."], ["jabón", "Lo que me hace falta. Nadie se atreve a decírmelo, así que me lo digo yo."]],
	"rastreadora": [["cuerda", "Algo que ate. Que no cruja y que no se vea de noche."]],
	"mensajero": [["pan", "Algo que aguante tres valles en un zurrón y siga pareciendo comida."]],
	"peregrina": [["castañas", "Algo caliente para las manos. Si luego se come, mejor."]],
	"mercader": [["vela", "Lo que uso para mirar mi género de noche. Y que nadie más lo mire."]]}
const BUENA := ["Está fría y pesa.", "Tiene un borde gastado de tanto bolsillo.", "Suena bien contra la mesa."]
const MALA := ["No pesa nada.", "Está tibia, y al soltarla no suena.", "Tiene la cara de la Reina por los dos lados."]

var vecino: Vecino
const CLIENTES := 4

var quedan: Array = PIDE.keys()
var cliente: Visita
var pide := []                ## [qué quiere, cómo lo dice]
var paga := 5
var falsa := false
var fallos := 0
var sisa := 0
var _mala := 0                ## a qué cliente le toca la moneda mala
var _espera := 1.5


func _ready() -> void:
	name = "Tienda"
	Guardia._barajar(quedan)
	quedan.resize(CLIENTES)
	_mala = Juego.azar.randi_range(1, quedan.size())
	Juego.decir("Quédate junto al puesto y habla con quien venga.", 4.0)


func _process(delta: float) -> void:
	if Juego.modo != Juego.Modo.JUGANDO or cliente:
		return
	_espera -= delta
	if _espera > 0.0:
		return
	if quedan.is_empty():
		_fin()
		return
	falsa = quedan.size() == _mala
	var q: String = quedan.pop_front()
	pide = Guardia._una(PIDE[q])
	paga = Guardia._una([5, 10])
	cliente = Visita.llega(q, CAMINO, func() -> void:
		cliente.dice("Buenas.")
		cliente.al_hablar = _pedir)


func _pedir() -> void:
	Juego.conversar(cliente.nombre, [pide[1]], cliente.retrato(), func() -> void:
		var opciones := []
		for que: String in PRECIOS:
			opciones.append({"texto": "%s, %s" % [que.capitalize(), Recursos.cuanto("moneda", PRECIOS[que])], "puede": true, "pega": "", "hace": _dar.bind(que)})
		Juego.elegir("«%s»" % pide[1], opciones), false)


func _dar(que: String) -> void:
	if que != pide[0]:
		fallos += 1
		cliente.dice(Guardia._una(["Eso no es. Pero bueno, piensa.", "¿Tengo yo cara de querer eso?", "No. Otra cosa."]))
		return
	cliente.al_hablar = _cobrar
	_cobrar()


func _cobrar() -> void:
	var vuelta: int = paga - PRECIOS[pide[0]]
	var cuentas := [vuelta - 1, vuelta, vuelta + 1]
	Guardia._barajar(cuentas)
	var opciones := cuentas.map(func(n: int) -> Dictionary:
		return {"texto": "Devolverle %d" % n, "puede": true, "pega": "", "hace": _devolver.bind(n - vuelta)})
	opciones.append({"texto": "Esta moneda no la quiero", "puede": true, "pega": "", "hace": _rechazar})
	Juego.elegir("Son %d. Te da una moneda de %d. %s" % [PRECIOS[pide[0]], paga, Guardia._una(MALA if falsa else BUENA)], opciones)


func _rechazar() -> void:
	if falsa:
		falsa = false
		cliente.dice("Anda. Pues me la dieron en el camino. Toma otra.")
	else:
		fallos += 1
		cliente.dice("¿Qué le pasa a mi moneda? Es la única que tengo.")


func _devolver(de_mas: int) -> void:
	if falsa or de_mas > 0:
		fallos += 1
	if de_mas < 0:
		sisa += 1
		Cosas.dar("moneda", 1, Juego.heroe.global_position)
	else:
		Sonido.tocar("cofre", 0.5)
	var v := cliente
	cliente = null
	_espera = 2.0
	v.al_hablar = Callable()
	v.dice(Guardia._una(["Hasta otra.", "Así da gusto.", "Dile a Rosa que se siente más."]))
	v.ir([CAMINO[0]] as Array[Vector2], func() -> void: v.queue_free())


func _fin() -> void:
	set_process(false)
	if sisa > 0:
		Favores.acabar("rosa", ["A ver la caja. Una, dos, tres...", "Falta. La cuento otra vez. Falta. Y yo no he sido.", "Yo cuento dos veces, ¿sabes? Siempre. Anda, vete."], -1)
	elif fallos == 0:
		Favores.acabar("rosa", ["A ver la caja. Una, dos, tres...", "Está todo. Y todos se han ido con lo que querían. Voy a contarlo otra vez porque no me lo creo.", "Está todo. Toma."], 3, {"moneda": 12})
	else:
		Favores.acabar("rosa", ["A ver la caja. Una, dos, tres...", "Más o menos. He tenido ayudantes peores. Uno era un perro.", "Toma, por el rato."], 2 if fallos <= 2 else 1, {"moneda": 8 if fallos <= 2 else 4})
