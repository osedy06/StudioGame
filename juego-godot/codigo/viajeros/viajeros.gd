class_name Viajeros
extends Node
## Quién está de paso en Robleda, cuándo llega y cuándo se va. Nunca hay más de dos a la vez, sin contar a quien se instala.
## Lo pone principal.gd una sola vez. Se guarda en Partida.ciudad.viajeros y se olvida al cambiar de vida.
## Los tiempos son segundos de juego.

const PRIMERO := 150.0        ## desde que empieza la partida
const ENTRE := 200.0          ## entre una llegada y la siguiente
const ESTANCIA := 520.0       ## lo que se queda cada uno
const A_LA_VEZ := 2
const AVISO := 80.0           ## con cuánto tiempo ve venir un ataque la rastreadora

## Por dónde va cada uno desde la puerta del bosque; el último punto es su sitio. "en": si acaba bajo techo, dónde y en qué punto.
const SITIOS := {
	"herborista": {"por": [Vector2(62, 6), Vector2(21, 6), Vector2(21, 24), Vector2(13.4, 24)], "paseo": 1.4},
	"peregrina": {"por": [Vector2(62, 6), Vector2(7.6, 6), Vector2(3.2, 7.2), Vector2(2.2, 10.6)], "paseo": 0.0},
	"rastreadora": {"por": [Vector2(62, 6), Vector2(44.6, 5.6)], "paseo": 1.6},
	"bardo": {"por": [Vector2(62, 6), Vector2(7.6, 6), Vector2(3.6, 2), Vector2(0, -5.6), Vector2(-9.3, -6.0)], "paseo": 0.0, "en": &"posada", "alli": Vector2(0.8, -2.9)},
	"forastero": {"por": [Vector2(62, 6), Vector2(35.0, 6.6)], "paseo": 0.0},
	"mensajero": {"por": [Vector2(62, 6), Vector2(7.6, 6), Vector2(3.2, 7.2), Vector2(2.2, 11.2), Vector2(-2.4, 10.8)], "paseo": 0.8},
	"mercader": {"por": [Vector2(62, 6), Vector2(28.4, 6.6), Vector2(28.4, 12.4)], "paseo": 0.0},
	"enviado": {"por": [Vector2(62, 6), Vector2(7.6, 6), Vector2(3.6, 2), Vector2(0.6, -5.8)], "paseo": 0.0}}   # el que gobierna: gobierno.gd

static var _yo: Viajeros
var cuerpos := {}             ## los que se ven en esta zona: id -> Viajero
var _zona: Zona
var _mira := 0.0


func _ready() -> void:
	_yo = self


# ---- Lo que se guarda -----------------------------------------------------------------------------------------

static func todo() -> Dictionary:
	var c := Asaltos.al_dia()
	if not c.has("viajeros"):
		c.viajeros = {"proximo": maxf(PRIMERO, Partida.tiempo + 40.0), "estan": {}, "cola": [], "veces": {}, "recados": {}}
	return c.viajeros


static func esta(id: String) -> bool:
	return todo().estan.has(id)


## Lo que ha pasado con él en esta visita.
static func de(id: String) -> Dictionary:
	return todo().estan[id]


## Que ese vecino lo diga, una sola vez, la próxima vez que se hable con él.
static func recado(vecino: String, texto: String) -> void:
	var r: Dictionary = todo().recados
	if not r.has(vecino):
		r[vecino] = []
	r[vecino].append(texto)


## Lo que un vecino tiene que decir por culpa de un viajero, y la carta si es para él. Se llama desde dialogos.gd.
static func al_hablar(vecino: String) -> PackedStringArray:
	var dice := PackedStringArray(todo().recados.get(vecino, []))
	todo().recados.erase(vecino)
	if todo().get("carta", "") == vecino:
		todo().erase("carta")
		dice = Papeles.entregar(vecino) + dice
	return dice


# ---- Ir y venir -----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_mira -= delta
	if _mira > 0.0 or Juego.modo != Juego.Modo.JUGANDO or not Juego.en_mundo or not Partida.hay() or not Juego.zona is ZonaMapa or not is_instance_valid(Juego.heroe):
		return
	_mira = 0.5
	if Juego.zona != _zona:
		_cambia_zona()
	var t := todo()
	if Asaltos.al_dia().activo.is_empty() and not Juego.en_pelea():
		for id: String in t.estan.keys():
			if Partida.tiempo >= float(t.estan[id].hasta) and not Romeria.con(id):
				se_va(id)
		if Partida.tiempo >= float(t.proximo) and not Favores.ocupado() and _de_paso() < A_LA_VEZ:
			llega(Gobierno.QUIEN if Gobierno.toca() else _siguiente())
	if esta("rastreadora"):
		_rastrear()


func _de_paso() -> int:
	var n := 0
	for id: String in todo().estan:
		n += int(not de(id).get("vive", false))
	return n


## A cada vuelta vienen todos, en otro orden.
func _siguiente() -> String:
	var t := todo()
	if t.cola.is_empty():
		t.cola = SITIOS.keys().filter(func(id: String) -> bool: return id != Gobierno.QUIEN and not esta(id))
		Guardia._barajar(t.cola)
	return t.cola.pop_front()


func llega(id: String) -> void:
	var t := todo()
	t.cola.erase(id)
	t.estan[id] = {"hasta": Partida.tiempo + ESTANCIA}
	t.veces[id] = int(t.veces.get(id, 0)) + 1
	t.proximo = Partida.tiempo + ENTRE
	Partida.marcar("vino_" + id)
	Papeles.preparar(id)
	_poner(id, true)


func se_va(id: String) -> void:
	todo().estan.erase(id)
	var v: Viajero = cuerpos.get(id)
	cuerpos.erase(id)
	if not is_instance_valid(v):
		return
	if Juego.zona is Robleda:
		v.dice("Bueno. El camino no se anda solo.")
		var vuelta: Array[Vector2] = []
		vuelta.assign(SITIOS[id].por.slice(0, -1))
		vuelta.reverse()
		v.marchar(vuelta)
	else:
		v.queue_free()


func _cambia_zona() -> void:
	_zona = Juego.zona
	cuerpos.clear()
	for id: String in todo().estan:
		_poner(id, false)
	Papeles.poner_plantas()
	Romeria.al_entrar()
	Encapuchado.al_entrar()
	Gobierno.al_entrar()


func _poner(id: String, andando: bool) -> void:
	if de(id).get("llego", false): # la peregrina se queda en el cementerio
		return
	var s: Dictionary = SITIOS[id]
	var por: Array[Vector2] = []
	por.assign(s.por)
	if Juego.zona.id == s.get("en", &"robleda"):
		if s.has("en"):
			por.assign([s.alli])
			andando = false
	elif not (andando and Juego.zona is Robleda):
		return
	var v := Viajero.nuevo(id, por, andando)
	v.paseo = s.paseo
	if s.has("en") and Juego.zona is Robleda: # entra en la casa y deja de verse
		v.marchar(por.slice(1))
	else:
		cuerpos[id] = v


# ---- La rastreadora --------------------------------------------------------------------------------------------

## Ve venir el ataque: queda decidido cuál y dónde, y ella dice por qué lado.
func _rastrear() -> void:
	var c := Asaltos.al_dia()
	if not c.activo.is_empty() or c.has("previsto") or c.proximo - Partida.tiempo > AVISO:
		return
	c.previsto = Asaltos.elegir()
	if c.previsto.is_empty():
		c.erase("previsto")
		return
	var v: Viajero = cuerpos.get("rastreadora")
	if is_instance_valid(v):
		v.dice("¡Huellas frescas! ¡%s!" % Papeles.LADO[c.previsto.sitio], 6.0)
		Juego.decir("Runa ha visto huellas: %s." % Papeles.LADO[c.previsto.sitio].to_lower(), 6.0)
