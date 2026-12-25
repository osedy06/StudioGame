class_name Romeria
extends Node3D
## Acompañar a la peregrina al cementerio. Anda despacio, cuenta su historia por el camino y se para si se queda sola.
## Si el héroe se va por otro lado, ella vuelve a la plaza y se le puede ofrecer otra vez.

const PASEO: Array[Vector2] = [Vector2(2.2, 10.6), Vector2(1.6, 13), Vector2(0.8, 24), Vector2(0.4, 45.6)]
const ALLI: Array[Vector2] = [Vector2(0.8, 19), Vector2(0.4, 32.6), Vector2(-16.5, 33), Vector2(-33, 33)]
const CERCA := 7.0
const SALEN: Array[Vector2] = [Vector2(-24, 31), Vector2(-24, 36)]      ## de dónde salen los que no quieren visitas
const CUENTA := ["De niña echábamos piedras al pozo, mi hermano y yo.", "Contábamos hasta oírla caer. Cuatro. Siempre cuatro.", "Un día contamos hasta treinta. Y no sonó."]
const CUENTA_ALLI := ["A la mañana siguiente la piedra estaba en mi ventana. Mojada.", "Mi hermano bajó a preguntar quién la había devuelto."]

static var actual: Romeria

var ella: Viajero
var frases: Array
var fuera := false            ## ya están en el cementerio
var monstruos: Array[Criatura] = []
var _hablo := 2.0
var _salieron := false
var _quejo := 0.0


static func con(id: String) -> bool:
	return id == "peregrina" and is_instance_valid(actual)


static func empezar(v: Viajero) -> void:
	_nueva(v, PASEO, CUENTA)
	var c := Asaltos.al_dia()
	c.proximo = maxf(c.proximo, Partida.tiempo + 300.0) # nadie ataca el pueblo mientras tanto
	v.dice("Despacio, que tengo toda la vida. Lo que queda.")


static func _nueva(v: Viajero, por: Array[Vector2], cuenta: Array) -> void:
	var r := Romeria.new()
	r.ella = v
	r.frases = cuenta.duplicate()
	actual = r
	v.valiente = true
	v.al_hablar = Callable()
	v.ir(por.slice(1), r._llega)
	Juego.zona.add_child(r)


## Al cambiar de zona: si iban juntos y esto es el cementerio, sigue a su lado. Se llama desde viajeros.gd.
static func al_entrar() -> void:
	if not Viajeros.esta("peregrina"):
		return
	var e := Viajeros.de("peregrina")
	var iba: bool = e.get("sale", false)
	e.sale = false
	if iba and Juego.zona is Cementerio:
		var v := Viajero.nuevo("peregrina", [ALLI[0]] as Array[Vector2], false)
		_nueva(v, ALLI, CUENTA_ALLI)
		actual.fuera = true


func _process(delta: float) -> void:
	if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(ella) or not is_instance_valid(Juego.heroe):
		return
	var d := Juego.heroe.global_position.distance_to(ella.global_position)
	monstruos = monstruos.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.viva())
	var espera := d > CERCA or not monstruos.is_empty()
	ella.parada = espera
	if d > CERCA and monstruos.is_empty():
		_quejo -= delta
		if _quejo <= 0.0:
			_quejo = 12.0
			ella.dice(Guardia._una(["No tan deprisa.", "¿Sigues ahí?", "Yo sola no voy."]))
		return
	_hablo -= 0.0 if espera else delta
	if _hablo <= 0.0 and not frases.is_empty():
		_hablo = 6.5
		ella.dice(frases.pop_front(), 5.5)
	if fuera and not _salieron and ella.position.x < -13.5:
		_salieron = true
		ella.dice("Ay. Estos no son familia.")
		for p in SALEN:
			var c: Criatura = Juego.zona.criatura(Esqueleto, p.x, p.y)
			Capas.separar_vivo(c)
			Efectos.polvo(c.position + Vector3.UP * 0.4, 18, 0.9, 0.6)
			monstruos.append(c)


func _llega() -> void:
	set_process(false)
	var e := Viajeros.de("peregrina")
	if not fuera:
		e.sale = true
		ella.visible = false
		Juego.decir("Adela ya va camino del cementerio.", 4.0)
		return
	e.llego = true
	e.hasta = Partida.tiempo + 30.0
	ella.al_hablar = func() -> void: Papeles.hablar("peregrina", ella)
	var primera := not Partida.bandera("bendecido")
	Partida.marcar("bendecido")
	if primera:
		Partida.corazones_extra += 1
	else:
		Cosas.dar("esencia", 4, ella.global_position)
	Partida.guardar()
	actual = null
	Juego.conversar(ella.nombre, ["Aquí es. La del nombre que cambia. Vengo todos los años a ver si ya pone el mío.",
		"Hoy pone el de mi hermano. Subió del pozo, ¿sabes? Al tercer día. Contento, seco y con su piedra en la mano.",
		"Vivió setenta años con nosotros. Y nunca, nunca, tiró otra piedra. Mi madre decía que era él. Yo le dejaba decirlo.",
		"No me mires así. Lo quise mucho, fuera quien fuera.",
		"Dame la mano. Que lo que te espere abajo tarde en contestar." + (" Ya está. ¿Notas cómo late?" if primera else "")], ella.retrato(), func() -> void:
			Juego.heroe.curar(99)
			Juego.heroe.corazones_cambiados.emit(Juego.heroe.corazones)
			queue_free(), false)
